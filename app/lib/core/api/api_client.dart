import 'dart:async';

import 'package:dio/dio.dart';

import '../config.dart';
import 'token_store.dart';

/// Error shown to the user. `offline` means the request never reached the server.
class ApiException implements Exception {
  ApiException(this.message, {this.status, this.code, this.details, this.offline = false});
  final String message;
  final int? status;
  final String? code;

  /// Extra fields from the server, e.g. {portal: 'parent'} for wrong_portal, {minutes: 15} for account_locked.
  final Map<String, dynamic>? details;
  final bool offline;

  bool get isAuth => status == 401;

  @override
  String toString() => message;

  static ApiException from(Object e) {
    if (e is ApiException) return e;
    if (e is DioException) {
      final data = e.response?.data;
      if (e.response == null) {
        return ApiException('offline', offline: true);
      }
      final msg = data is Map && data['message'] is String ? data['message'] as String : 'Something went wrong';
      final code = data is Map ? data['error'] as String? : null;
      final details = data is Map && data['details'] is Map ? (data['details'] as Map).cast<String, dynamic>() : null;
      return ApiException(msg, status: e.response?.statusCode, code: code, details: details);
    }
    return ApiException(e.toString());
  }
}

/// Dio client that adds the access token and transparently refreshes it once on 401.
class ApiClient {
  ApiClient(this._tokens, {this.onSessionExpired})
    : dio = Dio(
        BaseOptions(
          baseUrl: AppConfig.apiBaseUrl,
          connectTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 15),
          sendTimeout: const Duration(seconds: 15),
          contentType: 'application/json',
        ),
      ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final t = await _tokens.access();
          if (t != null && options.extra['noAuth'] != true) options.headers['Authorization'] = 'Bearer $t';
          handler.next(options);
        },
        onError: (err, handler) async {
          final req = err.requestOptions;
          if (err.response?.statusCode == 401 && req.extra['retried'] != true && req.extra['noAuth'] != true) {
            final ok = await _refresh();
            if (ok) {
              req.extra['retried'] = true;
              req.headers['Authorization'] = 'Bearer ${await _tokens.access()}';
              try {
                return handler.resolve(await dio.fetch(req));
              } on DioException catch (e) {
                return handler.next(e);
              }
            }
            onSessionExpired?.call();
          }
          handler.next(err);
        },
      ),
    );
  }

  final Dio dio;
  final TokenStore _tokens;
  final void Function()? onSessionExpired;
  Future<bool>? _refreshing;

  /// Concurrent 401s share a single refresh call (the server rotates refresh tokens).
  Future<bool> _refresh() => _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);

  Future<bool> _doRefresh() async {
    final rt = await _tokens.refresh();
    if (rt == null) return false;
    try {
      final res = await dio.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: {'refreshToken': rt},
        options: Options(extra: {'noAuth': true}),
      );
      await _tokens.save(res.data!['accessToken'] as String, res.data!['refreshToken'] as String);
      return true;
    } on DioException catch (e) {
      // Only a definite rejection logs the user out; a network failure keeps the session.
      if (e.response?.statusCode == 401) await _tokens.clear();
      return false;
    }
  }

  Future<T> get<T>(String path, {Map<String, dynamic>? query}) => _wrap(() => dio.get<T>(path, queryParameters: query));
  Future<T> post<T>(String path, [Object? body]) => _wrap(() => dio.post<T>(path, data: body ?? {}));
  Future<T> put<T>(String path, Object body) => _wrap(() => dio.put<T>(path, data: body));
  Future<T> patch<T>(String path, Object body) => _wrap(() => dio.patch<T>(path, data: body));

  Future<T> postNoAuth<T>(String path, Object body) => _wrap(
    () => dio.post<T>(
      path,
      data: body,
      options: Options(extra: {'noAuth': true}),
    ),
  );

  Future<T> _wrap<T>(Future<Response<T>> Function() f) async {
    try {
      return (await f()).data as T;
    } catch (e) {
      throw ApiException.from(e);
    }
  }
}
