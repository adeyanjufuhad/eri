import 'package:drift/native.dart';
import 'package:eri/data/db.dart';
import 'package:eri/features/sheets.dart';
import 'package:eri/providers.dart';
import 'package:eri/theme/eri_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// "Keep Eri running": battery savers must not stop the bank-alert listener.
void main() {
  setUpAll(() => eriGoogleFonts = false);
  const channel = MethodChannel('eri/notifications');
  late bool exempt;
  late List<String> calls;

  setUp(() {
    exempt = false;
    calls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      switch (call.method) {
        case 'isBatteryUnrestricted':
          return exempt;
        case 'manufacturer':
          return 'TECNO';
      }
      return null;
    });
  });
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null),
  );

  Future<void> pump(WidgetTester t) async {
    final db = EriDb(NativeDatabase.memory());
    addTearDown(db.close);
    await t.pumpWidget(
      ProviderScope(
        overrides: [dbProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: eriTheme(),
          home: const Scaffold(body: SingleChildScrollView(child: KeepRunningCard())),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('not exempt: one tap asks Android, and the Tecno tip points at the extra switch', (t) async {
    await pump(t);
    expect(find.text('Let Eri run in the background'), findsOneWidget);
    expect(find.textContaining('Phone Master'), findsOneWidget);
    await t.tap(find.text('Let Eri run in the background'));
    await t.pumpAndSettle();
    expect(calls, contains('askBatteryUnrestricted'));
    await t.tap(find.text('Open Eri’s App info'));
    await t.pumpAndSettle();
    expect(calls, contains('openAppSettings'));
  });

  testWidgets('exempt: says so instead of asking', (t) async {
    exempt = true;
    await pump(t);
    expect(find.text('Android will leave Eri running'), findsOneWidget);
    expect(find.text('Let Eri run in the background'), findsNothing);
  });

  test('every brand gets a tip', () {
    expect(KeepRunningCard.tipFor('XIAOMI'), contains('Autostart'));
    expect(KeepRunningCard.tipFor('SAMSUNG'), contains('Unrestricted'));
    expect(KeepRunningCard.tipFor('NOKIA'), contains('App info'));
  });
}
