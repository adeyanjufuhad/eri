import 'package:drift/native.dart';
import 'package:eri/data/db.dart';
import 'package:eri/features/account_screen.dart';
import 'package:eri/providers.dart';
import 'package:eri/theme/eri_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// Everyone signs in first: the form checks itself before anything goes over the network.
void main() {
  setUpAll(() => eriGoogleFonts = false);

  Future<void> pump(WidgetTester t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final db = EriDb(NativeDatabase.memory());
    addTearDown(db.close);
    await t.pumpWidget(
      ProviderScope(
        overrides: [dbProvider.overrideWithValue(db)],
        child: MaterialApp(theme: eriTheme(), home: const SignInScreen()),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('create account asks for a shop name, a real email and 8+ characters', (t) async {
    await pump(t);
    expect(find.text('Create your Eri account'), findsOneWidget);
    await t.tap(find.text('Create account'));
    await t.pumpAndSettle();
    expect(find.text('What’s your shop called?'), findsOneWidget);
    expect(find.text('Enter your email'), findsOneWidget);
    expect(find.text('At least 8 characters'), findsWidgets);
  });

  testWidgets('switching to sign in drops the shop name', (t) async {
    await pump(t);
    await t.tap(find.text('I already have an account'));
    await t.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Shop name'), findsNothing);
    expect(find.text('Sign in'), findsOneWidget);
  });
}
