import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:eri/account/auth.dart';
import 'package:eri/account/snapshot.dart';
import 'package:eri/canary/canary.dart' show canaryApiUrl;
import 'package:eri/data/db.dart';

// The vendor's books in the cloud: one row per account in Neon table `vendor_backups` (RLS: a user can only
// read and write their own row; guests get 403). Whole-snapshot upserts: simple, atomic, and right for one
// vendor on one phone at a time. A new phone signs in and restores the latest snapshot.

class RemoteBackup {
  const RemoteBackup({required this.snapshot, required this.updatedAt, this.device});
  final Map<String, dynamic> snapshot;
  final DateTime updatedAt;
  final String? device;
}

class CloudBackup {
  CloudBackup(this.db, this.auth, {http.Client? client}) : _http = client ?? http.Client();

  final EriDb db;
  final EriAuth auth;
  final http.Client _http;
  Timer? _soon;

  Future<Map<String, String>> _headers() async => {
    'Authorization': 'Bearer ${await auth.token()}',
    'Content-Type': 'application/json',
  };

  /// This account's backup, or null if it has none yet. A 5xx (the database waking from a nap) is retried once.
  Future<RemoteBackup?> fetch() async {
    late http.Response r;
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        r = await _http
            .get(Uri.parse('$canaryApiUrl/vendor_backups?select=snapshot,updated_at,device'), headers: await _headers())
            .timeout(const Duration(seconds: 30));
      } on AuthException {
        rethrow;
      } catch (_) {
        throw const AuthException('Couldn’t reach your backup. Check your data connection.');
      }
      if (r.statusCode < 500) break;
      if (attempt == 0) await Future<void>.delayed(EriAuth.retryPause);
    }
    if (r.statusCode != 200) throw AuthException('Couldn’t read your backup (${r.statusCode}).');
    final rows = jsonDecode(r.body) as List;
    if (rows.isEmpty) return null;
    final row = rows.first as Map<String, dynamic>;
    return RemoteBackup(
      snapshot: Map<String, dynamic>.from(row['snapshot'] as Map),
      updatedAt: DateTime.parse(row['updated_at'] as String).toLocal(),
      device: row['device'] as String?,
    );
  }

  /// Sends this phone's books up (replacing the account's previous backup). Returns when it was saved.
  Future<DateTime> upload({String? device}) async {
    final snap = await exportSnapshot(db);
    final r = await _http
        .post(
          Uri.parse('$canaryApiUrl/vendor_backups?on_conflict=user_id'),
          headers: {...await _headers(), 'Prefer': 'resolution=merge-duplicates,return=minimal'},
          body: jsonEncode({
            'snapshot': snap,
            'schema_version': snapshotVersion,
            'device': device,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          }),
        )
        .timeout(const Duration(seconds: 60));
    if (r.statusCode != 201 && r.statusCode != 200 && r.statusCode != 204) {
      throw AuthException('Backup didn’t go through (${r.statusCode}).');
    }
    final at = DateTime.now();
    await db.setSetting('backup_at', at.toIso8601String());
    return at;
  }

  /// Puts the account's backup on this phone (replacing what's here).
  Future<void> restore(RemoteBackup b) async {
    await importSnapshot(db, b.snapshot);
    await db.setSetting('backup_at', DateTime.now().toIso8601String());
  }

  /// Back up a little after the books change (several quick changes → one upload). Failures are quiet: the next
  /// change or the next time Eri goes to the background tries again.
  void soon({Duration after = const Duration(seconds: 20)}) {
    _soon?.cancel();
    _soon = Timer(after, () async {
      try {
        if (await auth.current() == null) return;
        if (await synced() || await catchUp()) await upload();
      } catch (_) {}
    });
  }

  static const _syncedKey = 'backup_synced';

  /// True once this phone and the account were matched up after signing in (backup restored, or this phone's
  /// books sent up, or the vendor chose). Until then an automatic backup must not run: if reading the backup
  /// failed at sign-in, uploading this phone's books could replace a good backup with an empty phone.
  /// No value at all means a phone signed in before this check existed: it was matched up then, so it counts.
  Future<bool> synced() async => await db.setting(_syncedKey) != '0';

  Future<void> markSynced(bool v) => db.setSetting(_syncedKey, v ? '1' : '0');

  /// Finishes what sign-in couldn't (e.g. the backup read failed). Returns true when an upload is now safe.
  /// No backup yet → this phone's books are the account's. Backup and an empty phone → restore it.
  /// Both have books → leave it for the vendor (Settings → Back up now, or the choice at the next sign-in).
  Future<bool> catchUp() async {
    final remote = await fetch();
    final local = await hasBooks(db);
    if (remote == null) {
      await markSynced(true);
      return local;
    }
    if (!local) {
      await restore(remote);
      await markSynced(true);
      return false;
    }
    return false;
  }

  void dispose() => _soon?.cancel();
}

/// Session storage in the app's own database.
class DbSessionStore implements SessionStore {
  DbSessionStore(this.db);
  final EriDb db;

  @override
  Future<String?> read(String key) => db.setting(key);

  @override
  Future<void> write(String key, String? value) async {
    if (value == null) {
      await (db.delete(db.appSettings)..where((t) => t.key.equals(key))).go();
    } else {
      await db.setSetting(key, value);
    }
  }
}
