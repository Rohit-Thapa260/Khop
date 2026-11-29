import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import 'api/api_client.dart';
import 'api/token_store.dart';
import 'storage/db.dart';

final tokenStoreProvider = Provider<TokenStore>((ref) => TokenStore());
final dbProvider = Provider<KhopDb>((ref) {
  final db = KhopDb();
  ref.onDispose(db.close);
  return db;
});

final apiProvider = Provider<ApiClient>((ref) {
  return ApiClient(ref.watch(tokenStoreProvider), onSessionExpired: () => ref.read(sessionProvider.notifier).expired());
});

// ---------------- Language ----------------

/// App language ('en' | 'ne'). Saved on the device and, when logged in, on the server too.
class LocaleController extends Notifier<String> {
  @override
  String build() => 'en';

  Future<void> load() async {
    final saved = await ref.read(tokenStoreProvider).readValue('lang');
    if (saved == 'en' || saved == 'ne') state = saved!;
  }

  Future<void> set(String lang, {bool syncServer = true}) async {
    state = lang;
    await ref.read(tokenStoreProvider).writeValue('lang', lang);
    final s = ref.read(sessionProvider);
    if (syncServer && s is SessionLoggedIn && s.me.language != lang) {
      try {
        final me = await ref.read(apiProvider).patch<Map<String, dynamic>>('/me', {'language': lang});
        ref.read(sessionProvider.notifier).setMe(Me.fromJson(me));
      } catch (_) {
        /* offline: the device setting still applies */
      }
    }
  }
}

final localeProvider = NotifierProvider<LocaleController, String>(LocaleController.new);
Locale localeOf(String lang) => Locale(lang);

// ---------------- Session ----------------

sealed class SessionState {
  const SessionState();
}

class SessionUnknown extends SessionState {
  const SessionUnknown();
}

class SessionLoggedOut extends SessionState {
  const SessionLoggedOut({this.expired = false});
  final bool expired;
}

class SessionLoggedIn extends SessionState {
  const SessionLoggedIn(this.me);
  final Me me;
}

class SessionController extends Notifier<SessionState> {
  @override
  SessionState build() => const SessionUnknown();

  ApiClient get _api => ref.read(apiProvider);
  TokenStore get _tokens => ref.read(tokenStoreProvider);
  KhopDb get _db => ref.read(dbProvider);

  /// Called at startup: restores the session from secure storage (works offline using the cached profile).
  Future<void> restore() async {
    await ref.read(localeProvider.notifier).load();
    if (await _tokens.refresh() == null) {
      state = const SessionLoggedOut();
      return;
    }
    try {
      final me = Me.fromJson(await _api.get<Map<String, dynamic>>('/me'));
      await _db.putCache('me', me.toJson());
      state = SessionLoggedIn(me);
    } on ApiException catch (e) {
      final cached = await _db.getCache('me');
      if (e.offline && cached != null) {
        state = SessionLoggedIn(Me.fromJson(cached.$1 as Map<String, dynamic>));
      } else if (e.isAuth) {
        await _tokens.clear();
        state = const SessionLoggedOut();
      } else if (cached != null) {
        state = SessionLoggedIn(Me.fromJson(cached.$1 as Map<String, dynamic>));
      } else {
        state = const SessionLoggedOut();
      }
    }
  }

  Future<Map<String, dynamic>> requestOtp(String phone) => _api.postNoAuth<Map<String, dynamic>>('/auth/otp/request', {
    'phone': phone,
    'language': ref.read(localeProvider),
  });

  Future<void> verifyOtp({required String phone, required String code, required String role}) async {
    final res = await _api.postNoAuth<Map<String, dynamic>>('/auth/otp/verify', {
      'phone': phone,
      'code': code,
      'role': role,
      'language': ref.read(localeProvider),
    });
    await _tokens.save(res['accessToken'] as String, res['refreshToken'] as String);
    final me = Me.fromJson(res['me'] as Map<String, dynamic>);
    await _db.putCache('me', me.toJson());
    // A returning user keeps their saved language.
    if (res['isNewUser'] != true && me.language != ref.read(localeProvider)) {
      await ref.read(localeProvider.notifier).set(me.language, syncServer: false);
    }
    state = SessionLoggedIn(me);
  }

  /// Re-reads /me (after joining a health post, approval, linking children...).
  Future<Me?> refreshMe() async {
    try {
      final me = Me.fromJson(await _api.get<Map<String, dynamic>>('/me'));
      await _db.putCache('me', me.toJson());
      state = SessionLoggedIn(me);
      return me;
    } catch (_) {
      return null;
    }
  }

  void setMe(Me me) {
    state = SessionLoggedIn(me);
    _db.putCache('me', me.toJson());
  }

  Future<void> logout({String? fcmToken}) async {
    final rt = await _tokens.refresh();
    if (rt != null) {
      try {
        await _api.postNoAuth('/auth/logout', {'refreshToken': rt, 'fcmToken': ?fcmToken});
      } catch (_) {
        /* best effort */
      }
    }
    await _tokens.clear();
    await _db.clearAll();
    state = const SessionLoggedOut();
  }

  void expired() {
    if (state is SessionLoggedIn) {
      _db.clearAll();
      state = const SessionLoggedOut(expired: true);
    }
  }
}

final sessionProvider = NotifierProvider<SessionController, SessionState>(SessionController.new);

Me? currentMe(Ref ref) {
  final s = ref.watch(sessionProvider);
  return s is SessionLoggedIn ? s.me : null;
}

// ---------------- Cached reads ----------------

/// A value from the API, or from the offline cache when the phone is offline.
class Cached<T> {
  const Cached(this.data, {this.stale = false, this.savedAt});
  final T data;
  final bool stale;
  final DateTime? savedAt;
}

/// GETs `path`; on success stores the JSON under `key`, when offline returns the stored copy.
Future<Cached<T>> cachedGet<T>(
  Ref ref,
  String key,
  String path,
  T Function(Object? json) parse, {
  Map<String, dynamic>? query,
}) async {
  final api = ref.read(apiProvider);
  final db = ref.read(dbProvider);
  try {
    final json = await api.get<Object?>(path, query: query);
    await db.putCache(key, json);
    unawaited(ref.read(syncProvider.notifier).sync());
    return Cached(parse(json));
  } on ApiException catch (e) {
    if (e.offline) {
      final c = await db.getCache(key);
      if (c != null) return Cached(parse(c.$1), stale: true, savedAt: c.$2);
    }
    rethrow;
  }
}

// ---------------- Offline queue ----------------

class SyncState {
  const SyncState({this.pending = const [], this.syncing = false});
  final List<PendingMutation> pending;
  final bool syncing;
  bool pendingFor(String childId) => pending.any((m) => m.childId == childId);
}

/// Replays queued writes when the server is reachable. Triggered after every successful read,
/// on app resume and every 30 s while something is waiting.
class SyncController extends Notifier<SyncState> {
  Timer? _timer;
  StreamSubscription<List<PendingMutation>>? _sub;

  @override
  SyncState build() {
    _sub = ref.read(dbProvider).watchPending().listen((rows) {
      state = SyncState(pending: rows, syncing: state.syncing);
      _timer?.cancel();
      if (rows.isNotEmpty) _timer = Timer.periodic(const Duration(seconds: 30), (_) => sync());
    });
    ref.onDispose(() {
      _timer?.cancel();
      _sub?.cancel();
    });
    return const SyncState();
  }

  /// Sends a write now, or queues it if the phone is offline. Returns the response, or null if queued.
  Future<Map<String, dynamic>?> submit({
    required String path,
    required Map<String, dynamic> body,
    String? childId,
  }) async {
    try {
      return await ref.read(apiProvider).post<Map<String, dynamic>>(path, body);
    } on ApiException catch (e) {
      if (!e.offline) rethrow;
      await ref.read(dbProvider).enqueue(method: 'POST', path: path, body: body, childId: childId);
      return null;
    }
  }

  Future<void> sync() async {
    if (state.syncing) return;
    final db = ref.read(dbProvider);
    final rows = await db.pending();
    if (rows.isEmpty) return;
    state = SyncState(pending: state.pending, syncing: true);
    final touched = <String>{};
    try {
      for (final m in rows) {
        try {
          await ref.read(apiProvider).post<Object?>(m.path, _decode(m.body));
          await db.removeMutation(m.id);
          if (m.childId != null) touched.add(m.childId!);
        } on ApiException catch (e) {
          if (e.offline) break; // still offline: keep order, try later
          // The server rejected it (e.g. dose already verified): drop it so the queue never jams.
          await db.removeMutation(m.id);
          if (m.childId != null) touched.add(m.childId!);
        }
      }
    } finally {
      state = SyncState(pending: await db.pending(), syncing: false);
    }
    if (touched.isNotEmpty) ref.read(dataVersionProvider.notifier).bump();
  }
}

Object? _decode(String s) => s.isEmpty ? null : jsonDecode(s);

final syncProvider = NotifierProvider<SyncController, SyncState>(SyncController.new);

/// Bumped whenever server data changed in the background (sync finished, push received),
/// so screens that watch it refetch.
class DataVersion extends Notifier<int> {
  @override
  int build() => 0;
  void bump() => state++;
}

final dataVersionProvider = NotifierProvider<DataVersion, int>(DataVersion.new);

/// Set when the user tapped "Register it" on the login screen, so R1 opens after the OTP.
class RegisterIntent extends Notifier<bool> {
  @override
  bool build() => false;
  void set(bool v) => state = v;
}

final registerIntentProvider = NotifierProvider<RegisterIntent, bool>(RegisterIntent.new);
