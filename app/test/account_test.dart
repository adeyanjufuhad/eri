import 'dart:convert';

import 'package:drift/native.dart';
import 'package:eri/account/auth.dart';
import 'package:eri/account/snapshot.dart';
import 'package:eri/data/db.dart';
import 'package:eri/listener/ingest.dart';
import 'package:eri/matching/sales.dart';
import 'package:eri/parsing/bank_alert.dart' as p;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class MemStore implements SessionStore {
  final m = <String, String>{};
  @override
  Future<String?> read(String key) async => m[key];
  @override
  Future<void> write(String key, String? value) async => value == null ? m.remove(key) : m[key] = value;
}

/// A JWT with the given exp (signature irrelevant here).
String fakeJwt(DateTime exp) {
  String b(Object o) => base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  return '${b({'alg': 'none'})}.${b({'sub': 'u1', 'exp': exp.millisecondsSinceEpoch ~/ 1000})}.sig';
}

void main() {
  group('backup snapshot', () {
    late EriDb a, b;
    setUp(() {
      a = EriDb(NativeDatabase.memory());
      b = EriDb(NativeDatabase.memory());
    });
    tearDown(() async {
      await a.close();
      await b.close();
    });

    Future<void> seed(EriDb db) async {
      final s = Sales(db);
      await s.addProduct(name: 'Ankara Gown', aliases: 'gown', sellPriceKobo: 2500000, costKobo: 1750000, qty: 4);
      await ingest(db, sales: s, [
        p.RawNotification(
          package: 'team.opay.pay',
          title: 'OPay',
          text: 'You have received ₦25,000.00 from CHIOMA OKAFOR. Note: ankara gown',
          postedAt: DateTime(2026, 12, 2, 10),
        ),
      ]);
      await db.setSetting('canary', 'off');
      await db.setSetting('account_cookie', 'secret-session');
      await db.setSetting('install_id', 'this-phone');
    }

    test('a new phone gets the same books back; the session, install id and alert text never travel', () async {
      await seed(a);
      final snap = jsonDecode(jsonEncode(await exportSnapshot(a))) as Map<String, dynamic>; // as it goes over the wire
      final wire = jsonEncode(snap);
      expect(wire, isNot(contains('secret-session')));
      expect(wire, isNot(contains('this-phone')));
      expect(snap.containsKey('raw_notifications'), isFalse);

      expect(await hasBooks(b), isFalse);
      await importSnapshot(b, snap);
      expect(await hasBooks(b), isTrue);

      final product = (await b.select(b.products).get()).single;
      expect(product.name, 'Ankara Gown');
      final ev = (await b.select(b.bankEvents).get()).single;
      expect(ev.amountKobo, 2500000);
      expect(ev.counterparty, 'CHIOMA OKAFOR');
      expect(await b.select(b.rawNotifications).get(), isEmpty); // the alert text stayed on the old phone
      expect((await b.select(b.matches).get()).length, (await a.select(a.matches).get()).length);
      expect(await b.setting('canary'), 'off');
      expect(await b.setting('account_cookie'), isNull);
    });

    test('restoring replaces this phone’s books, keeps its own sign-in, and is all-or-nothing', () async {
      await seed(a);
      final snap = await exportSnapshot(a);
      await Sales(b).addProduct(name: 'Old Cap', aliases: '', sellPriceKobo: 100000, costKobo: 50000, qty: 1);
      await b.setSetting('account_cookie', 'b-session');
      await importSnapshot(b, snap);
      expect((await b.select(b.products).get()).map((p) => p.name), ['Ankara Gown']);
      expect(await b.setting('account_cookie'), 'b-session');

      await expectLater(importSnapshot(b, {'version': 99}), throwsFormatException);
      expect((await b.select(b.products).get()).map((p) => p.name), ['Ankara Gown']); // untouched
    });

    test('an empty snapshot clears the books (sign-out)', () async {
      await seed(a);
      await importSnapshot(a, const {'version': snapshotVersion});
      expect(await hasBooks(a), isFalse);
      expect(await a.setting('account_cookie'), 'secret-session');
    });
  });

  group('email sign-in', () {
    const cookie = '__Secure-neon-auth.session_token=abc.def%2B';

    test('sign up keeps the session cookie; the Data API token is fetched once and cached', () async {
      var sessions = 0;
      final client = MockClient((r) async {
        if (r.url.path.endsWith('/sign-up/email')) {
          expect(r.headers['Origin'], isNotNull); // Neon Auth rejects requests without one
          return http.Response(
            jsonEncode({
              'token': 'raw',
              'user': {'email': 'ada@shop.ng', 'name': 'Adaeze Stores'},
            }),
            200,
            headers: {'set-cookie': '$cookie; Max-Age=604800; Path=/; HttpOnly; Secure'},
          );
        }
        if (r.url.path.endsWith('/get-session')) {
          sessions++;
          expect(r.headers['Cookie'], cookie);
          return http.Response(
            '{}',
            200,
            headers: {'set-auth-jwt': fakeJwt(DateTime.now().add(const Duration(minutes: 15)))},
          );
        }
        return http.Response('', 404);
      });
      final store = MemStore();
      final auth = EriAuth(store, client: client);
      final acct = await auth.signUp(email: ' ada@shop.ng ', password: 'longenough', shopName: 'Adaeze Stores');
      expect(acct.shopName, 'Adaeze Stores');
      expect(store.m['account_cookie'], cookie);
      expect((await auth.current())!.email, 'ada@shop.ng');
      await auth.token();
      await auth.token();
      expect(sessions, 1);
    });

    test('errors read like people talk', () async {
      Future<String> fail(String code, [int status = 401]) async {
        final auth = EriAuth(
          MemStore(),
          client: MockClient((_) async => http.Response(jsonEncode({'code': code}), status)),
        );
        try {
          await auth.signIn(email: 'a@b.co', password: 'whatever1');
        } on AuthException catch (e) {
          return e.message;
        }
        return 'no error';
      }

      expect(await fail('INVALID_EMAIL_OR_PASSWORD'), 'That email and password don’t match.');
      expect(await fail('USER_ALREADY_EXISTS_USE_ANOTHER_EMAIL', 422), contains('Sign in instead'));
      expect(await fail('PASSWORD_TOO_SHORT', 400), contains('8 characters'));
    });

    test('sign out forgets the session even offline', () async {
      final store = MemStore()
        ..m['account_cookie'] = cookie
        ..m['account_email'] = 'ada@shop.ng';
      final auth = EriAuth(store, client: MockClient((_) async => throw http.ClientException('offline')));
      await auth.signOut();
      expect(await auth.current(), isNull);
    });

    test('cookie and token helpers', () {
      expect(sessionCookie('a=1; Path=/, $cookie; Max-Age=604800; HttpOnly'), cookie);
      expect(sessionCookie(null), isNull);
      final exp = DateTime(2026, 12, 2, 12);
      expect(jwtExpiry(fakeJwt(exp)), exp);
      expect(jwtExpiry('not-a-jwt'), isNull);
    });
  });
}
