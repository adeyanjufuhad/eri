import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:eri/canary/canary.dart' show canaryAuthUrl;

// Sign in with email + password (Neon Auth / Managed Better Auth, the same project as Canary).
// Flow, checked against the live service on 2 Dec 2026:
//   POST /sign-up/email or /sign-in/email (needs an Origin header) → Set-Cookie: <…>.session_token (7 days)
//   GET  /get-session with that cookie → Set-Auth-Jwt: a ~15-minute token for the Data API (RLS by user id)
//   POST /sign-out → the session ends.
// The session cookie is kept in the app's private database (AppSettings), never anywhere else.

const authUrl = canaryAuthUrl;

/// Native apps send no Origin; Neon Auth requires one and allows localhost for this project.
const _origin = 'http://localhost:3000';

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Where the session lives between app launches (the app's own database in practice; a map in tests).
abstract class SessionStore {
  Future<String?> read(String key);
  Future<void> write(String key, String? value);
}

class Account {
  const Account({required this.email, required this.shopName});
  final String email;
  final String shopName;
}

class EriAuth {
  EriAuth(this.store, {http.Client? client}) : _http = client ?? http.Client();

  final SessionStore store;
  final http.Client _http;
  String? _jwt;
  DateTime _jwtUntil = DateTime.fromMillisecondsSinceEpoch(0);

  static const _cookieKey = 'account_cookie', _emailKey = 'account_email', _nameKey = 'account_name';

  Future<Account?> current() async {
    final cookie = await store.read(_cookieKey);
    final email = await store.read(_emailKey);
    if (cookie == null || email == null) return null;
    return Account(email: email, shopName: await store.read(_nameKey) ?? '');
  }

  Future<Account> signUp({required String email, required String password, required String shopName}) =>
      _enter('sign-up/email', {'email': email.trim(), 'password': password, 'name': shopName.trim()});

  Future<Account> signIn({required String email, required String password}) =>
      _enter('sign-in/email', {'email': email.trim(), 'password': password});

  /// Forgot password, step 1: emails a 6-digit code to [email]. The service answers the same whether or not the
  /// account exists, so nobody can use this to find out who has an Eri account.
  Future<void> sendResetCode(String email) async {
    final r = await _post('forget-password/email-otp', {'email': email.trim()});
    if (r.statusCode != 200) throw AuthException(_message(r));
  }

  /// Forgot password, step 2: the emailed [code] sets [newPassword], then signs in with it.
  Future<Account> resetPassword({required String email, required String code, required String newPassword}) async {
    final r = await _post('email-otp/reset-password', {
      'email': email.trim(),
      'otp': code.trim(),
      'password': newPassword,
    });
    if (r.statusCode != 200) throw AuthException(_message(r));
    return signIn(email: email, password: newPassword);
  }

  /// POST to the auth service. A 5xx is retried once after a short pause: the database behind it sleeps when
  /// idle, and the first request after a nap can fail while it wakes.
  Future<http.Response> _post(String path, Map<String, String> body) async {
    for (var attempt = 0; ; attempt++) {
      final http.Response r;
      try {
        r = await _http
            .post(
              Uri.parse('$authUrl/$path'),
              headers: {'Content-Type': 'application/json', 'Origin': _origin},
              body: jsonEncode(body),
            )
            .timeout(const Duration(seconds: 20));
      } catch (_) {
        throw const AuthException('Couldn’t reach Eri. Check your data connection and try again.');
      }
      if (r.statusCode < 500 || attempt >= 1) return r;
      await Future<void>.delayed(retryPause);
    }
  }

  /// How long to wait before retrying a server error (shorter in tests).
  static Duration retryPause = const Duration(milliseconds: 1500);

  Future<Account> _enter(String path, Map<String, String> body) async {
    final r = await _post(path, body);
    if (r.statusCode != 200) throw AuthException(_message(r));
    final cookie = sessionCookie(r.headers['set-cookie']);
    if (cookie == null) throw const AuthException('Sign-in didn’t complete. Please try again.');
    final user = (jsonDecode(r.body) as Map<String, dynamic>)['user'] as Map<String, dynamic>? ?? const {};
    final account = Account(
      email: (user['email'] as String?) ?? body['email']!,
      shopName: (user['name'] as String?) ?? body['name'] ?? '',
    );
    await store.write(_cookieKey, cookie);
    await store.write(_emailKey, account.email);
    await store.write(_nameKey, account.shopName);
    _jwt = null;
    return account;
  }

  /// A fresh Data API token (cached until a minute before it expires).
  Future<String> token() async {
    if (_jwt != null && DateTime.now().isBefore(_jwtUntil)) return _jwt!;
    final cookie = await store.read(_cookieKey);
    if (cookie == null) throw const AuthException('Please sign in again.');
    final http.Response r;
    try {
      r = await _http
          .get(Uri.parse('$authUrl/get-session'), headers: {'Cookie': cookie, 'Origin': _origin})
          .timeout(const Duration(seconds: 20));
    } catch (_) {
      throw const AuthException('Couldn’t reach Eri. Check your data connection and try again.');
    }
    final jwt = r.headers['set-auth-jwt'];
    if (r.statusCode != 200 || jwt == null || jwt.isEmpty) {
      throw const AuthException('Your sign-in has expired. Please sign in again.');
    }
    _jwt = jwt;
    _jwtUntil = (jwtExpiry(jwt) ?? DateTime.now().add(const Duration(minutes: 10))).subtract(
      const Duration(minutes: 1),
    );
    return jwt;
  }

  Future<void> signOut() async {
    final cookie = await store.read(_cookieKey);
    if (cookie != null) {
      try {
        await _http
            .post(
              Uri.parse('$authUrl/sign-out'),
              headers: {'Cookie': cookie, 'Origin': _origin, 'Content-Type': 'application/json'},
              body: '{}',
            )
            .timeout(const Duration(seconds: 10));
      } catch (_) {
        // offline: forget it here anyway; the session ends on its own in 7 days
      }
    }
    for (final k in [_cookieKey, _emailKey, _nameKey]) {
      await store.write(k, null);
    }
    _jwt = null;
  }
}

/// "__Secure-neon-auth.session_token=abc.def; Max-Age=…" (possibly several cookies joined by commas)
/// → "__Secure-neon-auth.session_token=abc.def", ready for a Cookie header.
String? sessionCookie(String? setCookie) {
  if (setCookie == null) return null;
  final m = RegExp(r'([^\s,;=]*session_token)=([^;,\s]+)').firstMatch(setCookie);
  return m == null ? null : '${m.group(1)}=${m.group(2)}';
}

/// The `exp` of a JWT, or null if it can't be read.
DateTime? jwtExpiry(String jwt) {
  try {
    var part = jwt.split('.')[1];
    part += '=' * ((4 - part.length % 4) % 4);
    final exp = (jsonDecode(utf8.decode(base64Url.decode(part))) as Map<String, dynamic>)['exp'];
    return exp is int ? DateTime.fromMillisecondsSinceEpoch(exp * 1000) : null;
  } catch (_) {
    return null;
  }
}

/// The service's error codes, in words a vendor understands.
String _message(http.Response r) {
  String? code;
  try {
    code = (jsonDecode(r.body) as Map<String, dynamic>)['code'] as String?;
  } catch (_) {}
  return switch (code) {
    'INVALID_EMAIL_OR_PASSWORD' => 'That email and password don’t match.',
    'USER_ALREADY_EXISTS' ||
    'USER_ALREADY_EXISTS_USE_ANOTHER_EMAIL' => 'There’s already an account with this email. Sign in instead.',
    'PASSWORD_TOO_SHORT' => 'Use a password of at least 8 characters.',
    'PASSWORD_TOO_LONG' => 'That password is too long.',
    'INVALID_EMAIL' => 'Check the email address.',
    'INVALID_OTP' => 'That code isn’t right. Check the email and try again.',
    'OTP_EXPIRED' => 'That code has expired. Send a new one.',
    'TOO_MANY_ATTEMPTS' => 'Too many wrong codes. Send a new one.',
    _ when r.statusCode == 429 => 'Too many tries. Wait a minute and try again.',
    _ when r.statusCode >= 500 => 'Eri’s server is waking up. Wait a few seconds and try again.',
    _ => 'Something went wrong (${r.statusCode}). Please try again.',
  };
}
