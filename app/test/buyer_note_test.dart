import 'package:eri/data/db.dart';
import 'package:eri/features/home_screen.dart';
import 'package:eri/theme/eri_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Every alert shows what the buyer typed on the transfer, or says there was nothing.
BankEvent credit(int id, {String? note}) => BankEvent(
  id: id,
  rawHash: 'h$id',
  bank: 'GTBank',
  direction: 'credit',
  amountKobo: 2500000,
  counterparty: 'CHIOMA OKAFOR',
  narration: note,
  occurredAt: DateTime(2026, 11, 30, 14, 14),
  parser: 'v1',
  confidence: 1,
);

void main() {
  setUpAll(() => eriGoogleFonts = false);

  Future<void> pump(WidgetTester t, BankEvent e) => t.pumpWidget(
    MaterialApp(
      theme: eriTheme(),
      home: Scaffold(body: EventTile(e)),
    ),
  );

  testWidgets('the buyer’s description shows on the alert, on its own line', (t) async {
    await pump(t, credit(1, note: 'ankara gown'));
    expect(find.text('CHIOMA OKAFOR'), findsOneWidget);
    expect(find.text('ankara gown'), findsOneWidget);
    expect(find.bySemanticsLabel('Description: ankara gown'), findsOneWidget);
  });

  testWidgets('no description: the alert says so instead of leaving a gap', (t) async {
    await pump(t, credit(2));
    expect(find.text('No description from the sender'), findsOneWidget);
  });
}
