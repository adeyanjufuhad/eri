import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:eri/data/db.dart';
import 'package:eri/matching/sales.dart';
import 'package:eri/parsing/bank_alert.dart' as p;

/// sha256 of the raw notification plus the time Android posted it. A re-delivery of the same notification keeps its
/// post time, so it is stored once; two real payments with identical text (same sender, same amount: common with
/// repeat customers) have different post times, so both count. Seen on a real phone, 27 Nov: OPay's second ₦100 was
/// dropped as a "duplicate" when the time wasn't in the hash.
String rawHash(p.RawNotification n) =>
    sha256.convert(utf8.encode('${n.package}\n${n.title}\n${n.text}\n${n.postedAt.millisecondsSinceEpoch}')).toString();

/// Stores each raw notification (on the phone only), parses it, and stores the bank event if it is one.
/// Each new credit then goes through the matching engine (sale logged with zero taps when it's sure).
/// Debits become expenses. Returns how many new bank events were added.
Future<int> ingest(EriDb db, Iterable<p.RawNotification> items, {Sales? sales}) async {
  final added = <int>[];
  // Eri never reads chat apps (30 Nov). The listener only forwards the vendor's bank apps, but a queue written by
  // an older version may still hold chat previews: drop them so chat text never reaches the alert log.
  final alerts = items.where((n) => !_chatApps.contains(n.package));
  await db.transaction(() async {
    for (final n in alerts) {
      final hash = rawHash(n);
      final alert = p.parseAlert(n);
      // insertReturningOrNull gives null when the hash is already stored (insert() would return the last rowid)
      final inserted = await db
          .into(db.rawNotifications)
          .insertReturningOrNull(
            RawNotificationsCompanion.insert(
              package: n.package,
              title: n.title,
              body: n.text,
              postedAt: n.postedAt,
              rawHash: hash,
              parsed: Value(alert != null),
            ),
            mode: InsertMode.insertOrIgnore,
          );
      if (inserted == null || alert == null) continue; // a repeat, or not a payment
      if (await _sameMoneyOtherChannel(db, n, alert)) continue;
      final ev = await db
          .into(db.bankEvents)
          .insertReturningOrNull(
            BankEventsCompanion.insert(
              rawHash: hash,
              bank: alert.bank,
              direction: alert.direction.name,
              amountKobo: alert.amountKobo,
              counterparty: Value(alert.counterparty),
              narration: Value(alert.narration),
              sessionId: Value(alert.sessionId),
              occurredAt: alert.occurredAt,
              confidence: alert.confidence,
            ),
            mode: InsertMode.insertOrIgnore,
          );
      if (ev != null) added.add(ev.id);
    }
  });
  final s = sales ?? Sales(db);
  for (final id in added) {
    await s.autoMatch(id);
    await s.autoExpense(id);
  }
  return added.length;
}

const _chatApps = {'com.whatsapp', 'com.whatsapp.w4b', 'com.instagram.android'};

final _bankApps = {for (final b in p.banks) ...b.packages};
bool _isBankApp(String package) => _bankApps.contains(package);

/// Many banks send the same payment twice: a push from their app and an SMS (seen on a real phone, 27 Nov: OPay's
/// app alert, then "OPayInfo … Amt:NGN100.00" by SMS 13 s later). Same bank, direction and amount within 2 minutes
/// on the OTHER channel is the same money, so it counts once. Same-channel repeats still count: those are real.
/// shortcut: two genuine identical payments arriving on different channels within 2 minutes would merge; rare, and
/// the vendor still sees the raw alert in the log.
Future<bool> _sameMoneyOtherChannel(EriDb db, p.RawNotification n, p.BankAlert alert) async {
  const window = Duration(minutes: 2);
  final near =
      await (db.select(db.bankEvents)..where(
            (e) =>
                e.bank.equals(alert.bank) &
                e.direction.equals(alert.direction.name) &
                e.amountKobo.equals(alert.amountKobo) &
                e.occurredAt.isBetweenValues(alert.occurredAt.subtract(window), alert.occurredAt.add(window)),
          ))
          .get();
  for (final e in near) {
    final raw = await (db.select(db.rawNotifications)..where((r) => r.rawHash.equals(e.rawHash))).getSingleOrNull();
    if (raw != null && _isBankApp(raw.package) != _isBankApp(n.package)) return true;
  }
  return false;
}
