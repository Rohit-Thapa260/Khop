import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Access and refresh tokens in the Android Keystore-backed secure storage.
class TokenStore {
  TokenStore([FlutterSecureStorage? storage]) : _s = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _s;
  String? _access; // memory cache, avoids a keystore read per request

  Future<String?> access() async => _access ??= await _s.read(key: 'access');
  Future<String?> refresh() => _s.read(key: 'refresh');

  Future<void> save(String access, String refresh) async {
    _access = access;
    await _s.write(key: 'access', value: access);
    await _s.write(key: 'refresh', value: refresh);
  }

  Future<void> clear() async {
    _access = null;
    await _s.delete(key: 'access');
    await _s.delete(key: 'refresh');
  }

  Future<String?> readValue(String key) => _s.read(key: key);
  Future<void> writeValue(String key, String value) => _s.write(key: key, value: value);
}
