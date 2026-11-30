import 'package:drift/native.dart';
import 'package:eri/data/db.dart';
import 'package:eri/features/sheets.dart';
import 'package:eri/features/widgets.dart';
import 'package:eri/providers.dart';
import 'package:eri/theme/eri_theme.dart';
import 'package:eri/theme/micro.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// Settings → "Bank apps Eri reads": the listener reads only what's ticked here (EriNotificationListener.kt).
void main() {
  const channel = MethodChannel('eri/notifications');
  late Set<String> saved;
  const onPhone = {'team.opay.pay', 'com.transsnet.palmpay'}; // OPay and PalmPay installed; GTBank isn't

  setUp(() {
    saved = {};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'getBankApps':
          return saved.toList();
        case 'setBankApps':
          saved = {...(call.arguments as List).cast<String>()};
          return null;
        case 'installedApps':
          return (call.arguments as List).cast<String>().where(onPhone.contains).toList();
      }
      return null;
    });
  });
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null),
  );

  Future<void> pumpSheet(WidgetTester tester) async {
    final db = EriDb(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [dbProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: eriTheme(),
          home: const Scaffold(body: SingleChildScrollView(child: SettingsSheet())),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  SquishSwitchTile tile(WidgetTester tester, String bank) =>
      tester.widget<SquishSwitchTile>(find.byKey(ValueKey('bank-$bank')));

  testWidgets('nothing is read until the vendor ticks a bank; ticking saves all its app packages', (tester) async {
    await pumpSheet(tester);
    expect(tile(tester, 'OPay').value, isFalse);
    expect(tile(tester, 'PalmPay').value, isFalse);

    await tester.tap(find.byKey(const ValueKey('bank-PalmPay')));
    await tester.pumpAndSettle();
    // PalmPay has two package names; both are saved so either app's alerts are read
    expect(saved, {'com.palmpay.android', 'com.transsnet.palmpay'});
    expect(tile(tester, 'PalmPay').value, isTrue);

    await tester.tap(find.byKey(const ValueKey('bank-PalmPay')));
    await tester.pumpAndSettle();
    expect(saved, isEmpty);
  });

  testWidgets('a bank whose app is not on the phone cannot be ticked', (tester) async {
    await pumpSheet(tester);
    expect(tile(tester, 'GTBank').onChanged, isNull);
    expect(find.text('Not on this phone'), findsWidgets);
    expect(tile(tester, 'OPay').onChanged, isNotNull);
  });

  testWidgets('Settings has a way out: the close button, or dragging the handle down', (tester) async {
    final db = EriDb(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [dbProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: eriTheme(),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showEriSheet<void>(context, (_) => const SettingsSheet()),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsNothing);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    // the handle sits just above the title, outside the scrolling content
    final handle = tester.getTopLeft(find.text('Settings')) + const Offset(150, -24);
    await tester.flingFrom(handle, const Offset(0, 400), 1500);
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsNothing);
  });
}
