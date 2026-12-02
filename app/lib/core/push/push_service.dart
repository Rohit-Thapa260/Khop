import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';
import '../router.dart';

/// Shown by Android itself when the app is in the background; nothing to do here.
@pragma('vm:entry-point')
Future<void> _onBackgroundMessage(RemoteMessage message) async {}

final pushServiceProvider = Provider<PushService>((ref) => PushService(ref));

/// Unread notification count for the bell badge.
final unreadCountProvider = FutureProvider<int>((ref) async {
  ref.watch(dataVersionProvider);
  if (ref.watch(sessionProvider) is! SessionLoggedIn) return 0;
  try {
    final r = await ref.read(apiProvider).get<Map<String, dynamic>>('/notifications/unread-count');
    return r['unread'] as int;
  } catch (_) {
    return 0;
  }
});

final scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

class PushService {
  PushService(this._ref);
  final Ref _ref;

  static bool available = false;
  String? _token;
  StreamSubscription<String>? _refreshSub;
  bool _listening = false;

  String? get token => _token;

  /// Initialises Firebase if the project has google-services.json; otherwise push is disabled.
  static Future<void> initFirebase() async {
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(_onBackgroundMessage);
      available = true;
    } catch (e) {
      available = false;
      debugPrint('[push] Firebase not configured, push disabled: $e');
    }
  }

  /// After login: ask permission (Android 13+), register the FCM token with the API, listen for taps.
  Future<void> onLogin() async {
    if (!available) return;
    try {
      final fm = FirebaseMessaging.instance;
      await fm.requestPermission();
      _token = await fm.getToken();
      if (_token != null) await _register(_token!);
      _refreshSub ??= fm.onTokenRefresh.listen((t) {
        _token = t;
        _register(t);
      });
      if (!_listening) {
        _listening = true;
        FirebaseMessaging.onMessage.listen(_onForeground);
        FirebaseMessaging.onMessageOpenedApp.listen(_open);
        final initial = await fm.getInitialMessage();
        if (initial != null) _open(initial);
      }
    } catch (e) {
      debugPrint('[push] setup failed: $e');
    }
  }

  Future<void> _register(String token) async {
    try {
      await _ref.read(apiProvider).post('/devices', {
        'fcmToken': token,
        'platform': defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
      });
    } catch (_) {
      /* retried on next login / token refresh */
    }
  }

  /// Account-level events change what the router allows, so re-read /me before routing.
  Future<void> _refreshIfAccountEvent(RemoteMessage m) async {
    final type = m.data['type'] as String? ?? '';
    if (type.startsWith('hp_') || type.startsWith('staff_')) {
      await _ref.read(sessionProvider.notifier).refreshMe();
    }
  }

  Future<void> _onForeground(RemoteMessage m) async {
    _ref.read(dataVersionProvider.notifier).bump();
    await _refreshIfAccountEvent(m);
    final title = m.notification?.title;
    if (title == null) return;
    final route = m.data['route'] as String?;
    scaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text(title),
        action: route == null ? null : SnackBarAction(label: '›', onPressed: () => _go(route)),
      ),
    );
  }

  Future<void> _open(RemoteMessage m) async {
    _ref.read(dataVersionProvider.notifier).bump();
    await _refreshIfAccountEvent(m);
    final route = m.data['route'] as String?;
    if (route != null) _go(route);
  }

  /// Opens the screen named in the notification (e.g. `/schedule/CHILD_ID`).
  void _go(String route) => _ref.read(routerProvider).push(route);
}
