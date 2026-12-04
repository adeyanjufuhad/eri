import 'package:drift/native.dart';
import 'package:eri/data/db.dart';
import 'package:eri/listener/ingest.dart';
import 'package:eri/matching/expenses.dart';
import 'package:eri/matching/sales.dart';
import 'package:eri/parsing/bank_alert.dart' as p;
import 'package:eri/receipts/receipt.dart';
import 'package:eri/receipts/receipt_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late EriDb db;
  setUp(() => db = EriDb(NativeDatabase.memory()));
  tearDown(() => db.close());

  final t0 = DateTime(2026, 11, 24, 14, 0);
  p.RawNotification n(String pkg, String title, String text, int minute) => p.RawNotification(
    package: pkg,
    title: title,
    text: text,
    postedAt: t0.add(Duration(minutes: minute)),
  );

  test('chat apps are never read: a WhatsApp "I don pay" is dropped, nothing stored, no claim', () async {
    // the listener only forwards picked bank apps; this is a queue left by an older version
    final added = await ingest(db, [n('com.whatsapp', 'Tunde Bakare', 'I don pay, check am 🙏 ₦45,000', 0)]);
    expect(added, 0);
    expect(await db.select(db.rawNotifications).get(), isEmpty);
    expect(await db.select(db.paymentClaims).get(), isEmpty);
  });

  test('debits become expenses; the vendor’s correction is remembered for that recipient', () async {
    final sales = Sales(db);
    await ingest(db, [n('team.opay.pay', 'OPay', 'You sent ₦4,150.00 to GIG LOGISTICS.', 0)], sales: sales);
    expect((await db.select(db.expenses).getSingle()).category, 'dispatch');

    await ingest(db, [n('team.opay.pay', 'OPay', 'You sent ₦50,000.00 to ADA OBI.', 1)], sales: sales);
    final ada = (await db.select(db.bankEvents).get()).last;
    await sales.setExpenseCategory(ada.id, ExpenseCategory.supplier);
    await ingest(db, [n('team.opay.pay', 'OPay', 'You sent ₦30,000.00 to ADA OBI.', 2)], sales: sales);
    final cats = (await db.select(db.expenses).get()).map((e) => e.category).toList();
    expect(cats, ['dispatch', 'supplier', 'supplier']);
  });

  test('a wrong debit can be deleted (alert + expense gone, never read in again) and Undo puts it back', () async {
    final sales = Sales(db);
    final alert = n('team.opay.pay', 'OPay', 'You sent ₦4,150.00 to GIG LOGISTICS.', 0);
    await ingest(db, [alert], sales: sales);
    final ev = await db.select(db.bankEvents).getSingle();
    final before = await db.select(db.expenses).getSingle();

    final gone = await sales.deleteDebit(ev.id);
    expect(gone, isNotNull);
    expect(await db.select(db.bankEvents).get(), isEmpty);
    expect(await db.select(db.expenses).get(), isEmpty);

    // the same notification replayed from the queue stays out
    expect(await ingest(db, [alert], sales: sales), 0);
    expect(await db.select(db.bankEvents).get(), isEmpty);

    await sales.restoreDebit(gone!);
    expect((await db.select(db.bankEvents).getSingle()).id, ev.id);
    expect(await db.select(db.expenses).getSingle(), before);
  });

  test('only debits can be deleted: a credit is left alone', () async {
    final sales = Sales(db);
    await ingest(db, [
      n('com.moniepoint.personal', 'Moniepoint', 'Credit Alert! NGN 4,500.00 from TUNDE BAKARE.', 0),
    ], sales: sales);
    final ev = await db.select(db.bankEvents).getSingle();
    expect(await sales.deleteDebit(ev.id), isNull);
    expect(await db.select(db.bankEvents).get(), hasLength(1));
  });

  test('receipt check: edited screenshot → mismatch, stored without the image', () async {
    await ingest(db, [
      n('com.moniepoint.personal', 'Moniepoint', 'Credit Alert! NGN 4,500.00 from TUNDE BAKARE.', 9),
    ]);
    final r = await Receipts(db).checkText(
      'Transfer receipt\nAmount  ₦45,000.00\nSender  TUNDE BAKARE\nMoniepoint\n24 Nov 2026 · 2:14 PM',
      imageHash: 'abc',
      now: t0.add(const Duration(minutes: 20)),
    );
    expect(r.verdict.verdict, Verdict.mismatch);
    final row = await db.select(db.receiptChecks).getSingle();
    expect(row.verdict, 'mismatch');
    expect(row.imageHash, 'abc');
  });
}
