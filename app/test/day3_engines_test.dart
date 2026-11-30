import 'package:eri/matching/expenses.dart';
import 'package:eri/receipts/receipt.dart';
import 'package:flutter_test/flutter_test.dart';

// SYNTHETIC receipt texts (written to look like real ones). Replace with real, redacted samples.
void main() {
  group('expenses', () {
    test('keywords', () {
      expect(classifyDebit(counterparty: 'GIG LOGISTICS'), ExpenseCategory.dispatch);
      expect(classifyDebit(counterparty: 'FACEBK ADS', narration: 'meta ads boost'), ExpenseCategory.ads);
      expect(classifyDebit(narration: 'MTN airtime'), ExpenseCategory.dataAirtime);
      expect(classifyDebit(counterparty: 'BALOGUN MARKET FABRICS'), ExpenseCategory.supplier);
      expect(classifyDebit(counterparty: 'ADA OBI'), ExpenseCategory.other);
    });
    test('the vendor’s earlier choice wins', () {
      expect(
        classifyDebit(counterparty: 'ADA OBI', remembered: {'ada obi': ExpenseCategory.supplier}),
        ExpenseCategory.supplier,
      );
    });
  });

  group('receipts', () {
    const real = '''
Transfer receipt
Successful
Amount
₦25,000.00
Sender
CHIOMA OKAFOR
Beneficiary
ADAEZE STORES
GTBank
21 Nov 2026 · 2:14 PM
Session ID
000013261121141408123456''';

    test('parses a labelled receipt', () {
      final f = parseReceipt(real);
      expect(f.amountKobo, 2500000);
      expect(f.sender, 'CHIOMA OKAFOR');
      expect(f.recipient, 'ADAEZE STORES');
      expect(f.bank, 'GTBank');
      expect(f.time, DateTime(2026, 11, 21, 14, 14));
      expect(f.sessionId, '000013261121141408123456');
    });

    test('other date formats', () {
      expect(parseReceipt('Nov 21, 2026 2:14 PM').time, DateTime(2026, 11, 21, 14, 14));
      expect(parseReceipt('2026-11-21 14:14:08').time, DateTime(2026, 11, 21, 14, 14));
      expect(parseReceipt('21/11/2026 14:14').time, DateTime(2026, 11, 21, 14, 14));
    });

    test('no label: largest naira figure, ignoring balance and fees', () {
      final f = parseReceipt('You sent ₦45,000.00\nFee ₦10.75\nBalance ₦912,300.00');
      expect(f.amountKobo, 4500000);
    });

    final now = DateTime(2026, 11, 21, 14, 30);
    ReceiptCredit rc(int id, int kobo, int h, int m, String who) => ReceiptCredit(
      id: id,
      amountKobo: kobo,
      occurredAt: DateTime(2026, 11, 21, h, m),
      counterparty: who,
      bank: 'GTBank',
    );

    test('real receipt → landed', () {
      final v = checkReceipt(parseReceipt(real), [rc(1, 2500000, 14, 14, 'CHIOMA OKAFOR')], now: now);
      expect(v.verdict, Verdict.landed);
      expect(v.bankEventId, 1);
      expect(v.reasons.single, contains('2:14 PM'));
    });

    test('edited amount → mismatch with the closest real credit (the landing page story)', () {
      final fake = parseReceipt('Amount\n₦45,000.00\nSender\nTUNDE BAKARE\nMoniepoint\n21 Nov 2026 · 2:14 PM');
      final v = checkReceipt(fake, [rc(2, 450000, 14, 9, 'TUNDE BAKARE')], now: now);
      expect(v.verdict, Verdict.mismatch);
      expect(v.reasons.last, 'The amount looks edited: ₦4,500 → ₦45,000.');
    });

    test('nothing landed → not received', () {
      final fake = parseReceipt('Amount\n₦45,000.00\nSender\nTUNDE BAKARE\n21 Nov 2026 · 2:14 PM');
      final v = checkReceipt(fake, [rc(3, 1800000, 14, 5, 'AMAKA EZE')], now: now);
      expect(v.verdict, Verdict.notReceived);
    });

    test('no amount → unreadable, not a false accusation', () {
      expect(checkReceipt(parseReceipt('blurry photo'), const [], now: now).verdict, Verdict.unreadable);
    });
  });
}
