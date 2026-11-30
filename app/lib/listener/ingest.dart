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
  // Bank apps only (30 Nov): no Messages/SMS, no chat apps, nothing else. The listener already forwards just the
  // bank apps the vendor ticked; this is the backstop for anything else (e.g. a queue written by an older version).
  final alerts = items.where((n) => _isBankApp(n.package));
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

final _bankApps = {for (final b in p.banks) ...b.packages};
bool _isBankApp(String package) => _bankApps.contains(package);
