import 'package:drift/drift.dart';
import 'package:eri/data/db.dart';

// A vendor's books as one JSON document, for the cloud backup (lib/account/cloud_backup.dart).
// IN: products, stock, orders + items, sales (matches), parsed bank alerts (amount, sender, note, time, hash),
//     expenses, ignore rules, receipt checks (fields only, never the image), settings.
// NEVER: raw notification text (raw_notifications stays on the phone), the retired chat-claim previews,
//     the account session, or this install's id.

const snapshotVersion = 1;

/// Settings that belong to this phone or this sign-in, not to the vendor's books.
bool _phoneOnly(String key) => key.startsWith('account_') || key.startsWith('backup_') || key == 'install_id';

Future<Map<String, dynamic>> exportSnapshot(EriDb db) async {
  List<Map<String, dynamic>> rows(List<DataClass> list) => [for (final r in list) r.toJson()];
  return {
    'version': snapshotVersion,
    'products': rows(await db.select(db.products).get()),
    'orders': rows(await db.select(db.orders).get()),
    'order_items': rows(await db.select(db.orderItems).get()),
    'bank_events': rows(await db.select(db.bankEvents).get()),
    'matches': rows(await db.select(db.matches).get()),
    'stock_movements': rows(await db.select(db.stockMovements).get()),
    'expenses': rows(await db.select(db.expenses).get()),
    'ignore_rules': rows(await db.select(db.ignoreRules).get()),
    'receipt_checks': rows(await db.select(db.receiptChecks).get()),
    'settings': [
      for (final s in await db.select(db.appSettings).get())
        if (!_phoneOnly(s.key)) s.toJson(),
    ],
  };
}

/// True when this phone has any of the vendor's own data (so a restore would overwrite something).
Future<bool> hasBooks(EriDb db) async {
  for (final t in <TableInfo<Table, Object?>>[db.products, db.bankEvents, db.orders]) {
    final n = await (db.selectOnly(t)..addColumns([countAll()])).map((r) => r.read(countAll())).getSingle();
    if ((n ?? 0) > 0) return true;
  }
  return false;
}

/// Replaces this phone's books with [snap], in one transaction (all or nothing). Raw alerts stay: they're the
/// phone's own and never in a backup; account and install settings stay too.
Future<void> importSnapshot(EriDb db, Map<String, dynamic> snap) async {
  final v = snap['version'];
  if (v is! int || v > snapshotVersion) {
    throw const FormatException('This backup is from a newer Eri. Update the app first.');
  }
  List<Map<String, dynamic>> list(String k) => [
    for (final r in (snap[k] as List? ?? const [])) Map<String, dynamic>.from(r as Map),
  ];

  await db.transaction(() async {
    // children first (foreign keys are on)
    await db.delete(db.receiptChecks).go();
    await db.delete(db.paymentClaims).go(); // retired feature; its rows point at bank events
    await db.delete(db.expenses).go();
    await db.delete(db.matches).go();
    await db.delete(db.stockMovements).go();
    await db.delete(db.orderItems).go();
    await db.delete(db.orders).go();
    await db.delete(db.bankEvents).go();
    await db.delete(db.products).go();
    await db.delete(db.ignoreRules).go();
    for (final s in await db.select(db.appSettings).get()) {
      if (!_phoneOnly(s.key)) await (db.delete(db.appSettings)..where((t) => t.key.equals(s.key))).go();
    }

    // parents first
    await db.batch((b) {
      b.insertAll(db.products, [for (final r in list('products')) Product.fromJson(r)]);
      b.insertAll(db.orders, [for (final r in list('orders')) Order.fromJson(r)]);
      b.insertAll(db.orderItems, [for (final r in list('order_items')) OrderItem.fromJson(r)]);
      b.insertAll(db.bankEvents, [for (final r in list('bank_events')) BankEvent.fromJson(r)]);
      b.insertAll(db.matches, [for (final r in list('matches')) SaleMatch.fromJson(r)]);
      b.insertAll(db.stockMovements, [for (final r in list('stock_movements')) StockMovement.fromJson(r)]);
      b.insertAll(db.expenses, [for (final r in list('expenses')) Expense.fromJson(r)]);
      b.insertAll(db.ignoreRules, [for (final r in list('ignore_rules')) IgnoreRule.fromJson(r)]);
      b.insertAll(db.receiptChecks, [for (final r in list('receipt_checks')) ReceiptCheck.fromJson(r)]);
      b.insertAll(db.appSettings, [
        for (final r in list('settings'))
          if (!_phoneOnly(r['key'] as String)) AppSetting.fromJson(r),
      ], mode: InsertMode.insertOrReplace);
    });
  });
}
