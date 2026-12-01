import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:eri/parsing/bank_alert.dart';

/// Dart side of android/.../EriNotificationListener.kt + MainActivity.kt.
/// The listener queues notifications from the vendor's chosen bank apps; [drain] takes them out of the queue.
/// In the browser preview there is no listener: everything reports "no access, nothing queued".
class NotificationBridge {
  static const _methods = MethodChannel('eri/notifications');
  static const _ping = EventChannel('eri/notifications/ping');

  Future<bool> isPermissionGranted() async {
    if (kIsWeb) return false;
    return await _methods.invokeMethod<bool>('isPermissionGranted').catchError((_) => false) ?? false;
  }

  Future<void> openPermissionSettings() async {
    if (!kIsWeb) await _methods.invokeMethod<void>('openPermissionSettings');
  }

  /// The bank apps Eri reads (package names). Stored natively so the listener can check it while Eri is closed.
  /// Empty until the vendor picks: nothing is read.
  Future<Set<String>> bankApps() async {
    if (kIsWeb) return const {};
    final list = await _methods.invokeListMethod<String>('getBankApps').catchError((_) => <String>[]);
    return {...?list};
  }

  Future<void> setBankApps(Set<String> packages) async {
    if (!kIsWeb) await _methods.invokeMethod<void>('setBankApps', packages.toList());
  }

  /// Which of [packages] are installed on this phone.
  Future<Set<String>> installedApps(Iterable<String> packages) async {
    if (kIsWeb) return const {};
    final list = await _methods
        .invokeListMethod<String>('installedApps', packages.toList())
        .catchError((_) => <String>[]);
    return {...?list};
  }

  /// Fires whenever the listener queues something while the app is open.
  Stream<void> get pings => kIsWeb ? const Stream.empty() : _ping.receiveBroadcastStream().map((_) {});

  Future<List<RawNotification>> drain() async {
    if (kIsWeb) return const [];
    final json = await _methods.invokeMethod<String>('drain') ?? '[]';
    return [
      for (final m in (jsonDecode(json) as List).cast<Map<String, dynamic>>())
        RawNotification(
          package: m['package'] as String,
          title: m['title'] as String? ?? '',
          text: m['text'] as String? ?? '',
          postedAt: DateTime.fromMillisecondsSinceEpoch(m['postedAt'] as int),
        ),
    ];
  }
}
