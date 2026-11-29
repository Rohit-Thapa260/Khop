import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khop/core/api/api_client.dart';
import 'package:khop/core/api/token_store.dart';
import 'package:khop/core/providers.dart';
import 'package:khop/core/storage/db.dart';
import 'package:khop/core/theme/theme.dart';
import 'package:khop/l10n/gen/app_localizations.dart';
import 'package:khop/models/models.dart';

/// API double: answers GETs from a route table and records writes.
class FakeApi extends ApiClient {
  FakeApi(this.routes) : super(TokenStore());
  final Map<String, Object? Function(Map<String, dynamic>? query)> routes;
  final posts = <(String, Object?)>[];
  bool offline = false;

  Object? _answer(String path, [Map<String, dynamic>? q]) {
    if (offline) throw ApiException('offline', offline: true);
    final h = routes[path];
    if (h == null) throw ApiException('No fake route for $path', status: 404);
    return h(q);
  }

  @override
  Future<T> get<T>(String path, {Map<String, dynamic>? query}) async => _answer(path, query) as T;

  @override
  Future<T> post<T>(String path, [Object? body]) async {
    posts.add((path, body));
    if (offline) throw ApiException('offline', offline: true);
    return (routes[path]?.call(null) ?? <String, dynamic>{}) as T;
  }

  @override
  Future<T> postNoAuth<T>(String path, Object body) => post<T>(path, body);

  @override
  Future<T> put<T>(String path, Object body) => post<T>(path, body);

  @override
  Future<T> patch<T>(String path, Object body) => post<T>(path, body);
}

class _LoggedIn extends SessionController {
  _LoggedIn(this.me);
  final Me me;
  @override
  SessionState build() => SessionLoggedIn(me);
}

class _LoggedOut extends SessionController {
  @override
  SessionState build() => const SessionLoggedOut();
}

class _Lang extends LocaleController {
  _Lang(this.lang);
  final String lang;
  @override
  String build() => lang;
}

bool _fontsLoaded = false;

/// Loads Mukta from assets/fonts so text renders as on the phone (tests use a box font otherwise).
Future<void> loadFonts() async {
  if (_fontsLoaded) return;
  final loader = FontLoader('Mukta');
  for (final w in ['Regular', 'SemiBold', 'Bold', 'ExtraBold']) {
    final bytes = File('assets/fonts/Mukta-$w.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
  _fontsLoaded = true;
}

/// Pumps [child] at a 390 x 844 phone size with the Khop theme, localisations and fake providers.
Future<FakeApi> pumpScreen(
  WidgetTester tester,
  Widget child, {
  Map<String, Object? Function(Map<String, dynamic>?)> routes = const {},
  Map<String, dynamic>? me,
  String lang = 'en',
}) async {
  await loadFonts();
  tester.view.physicalSize = const Size(780, 1688);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final api = FakeApi({...routes});
  final db = KhopDb(NativeDatabase.memory());
  addTearDown(db.close);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        apiProvider.overrideWithValue(api),
        dbProvider.overrideWithValue(db),
        sessionProvider.overrideWith(() => me == null ? _LoggedOut() : _LoggedIn(Me.fromJson(me))),
        localeProvider.overrideWith(() => _Lang(lang)),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildKhopTheme(),
        locale: Locale(lang),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: child,
      ),
    ),
  );
  // Let futures resolve and SVGs decode (real async work happens outside the fake clock).
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 100));
  }
  return api;
}

/// testWidgets that unmounts the tree at the end, so drift's stream-close timers run inside the test.
void screenTest(String description, Future<void> Function(WidgetTester tester) body, {Object? tags}) {
  testWidgets(description, (tester) async {
    await body(tester);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }, tags: tags);
}
