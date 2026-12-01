import 'package:drift/native.dart';
import 'package:eri/data/db.dart';
import 'package:eri/features/welcome_screen.dart';
import 'package:eri/providers.dart';
import 'package:eri/theme/eri_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

// A new user is asked which bank apps they use before Eri asks for notification access.
void main() {
  setUpAll(() => eriGoogleFonts = false);
  const channel = MethodChannel('eri/notifications');
  late Set<String> saved;

  setUp(() {
    saved = {};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'isPermissionGranted':
          return false;
        case 'getBankApps':
          return saved.toList();
        case 'setBankApps':
          saved = {...(call.arguments as List).cast<String>()};
          return null;
        case 'installedApps':
          return (call.arguments as List).cast<String>().where((p) => p == 'team.opay.pay').toList();
      }
      return null;
    });
  });
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null),
  );

  testWidgets('the bank step holds Continue until a bank app is ticked', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final db = EriDb(NativeDatabase.memory());
    addTearDown(db.close);
    final router = GoRouter(
      initialLocation: '/welcome',
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Scaffold(body: Text('Today'))),
        GoRoute(path: '/welcome', builder: (_, _) => const WelcomeScreen()),
      ],
    );
    await t.pumpWidget(
      ProviderScope(
        overrides: [dbProvider.overrideWithValue(db)],
        child: MaterialApp.router(theme: eriTheme(), routerConfig: router),
      ),
    );
    await t.pumpAndSettle();

    Future<void> next() async {
      await t.ensureVisible(find.text('Continue'));
      await t.pumpAndSettle();
      await t.tap(find.text('Continue'));
      await t.pumpAndSettle();
    }

    await next();
    await next();
    expect(find.text('Which bank apps do you use?'), findsOneWidget);

    // nothing ticked: Continue does nothing
    await next();
    expect(find.text('Which bank apps do you use?'), findsOneWidget);

    await t.ensureVisible(find.byKey(const ValueKey('bank-OPay')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('bank-OPay')));
    await t.pumpAndSettle();
    expect(saved, contains('team.opay.pay'));
    await next();
    // battery savers: optional, never blocks
    expect(find.text('Keep Eri running'), findsWidgets);
    await next();
    await t.ensureVisible(find.text('Allow notification access'));
    expect(find.text('Turn on bank alerts'), findsOneWidget);
    expect(find.text('Allow notification access'), findsOneWidget);
  });
}
