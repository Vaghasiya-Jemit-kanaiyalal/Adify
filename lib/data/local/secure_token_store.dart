import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Hardware/Keystore-backed secure storage for session tokens (`S-11`).
/// Never store JWTs, refresh tokens, or secrets in plain `SharedPreferences`.
class SecureTokenStore {
  SecureTokenStore({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  final FlutterSecureStorage _storage;

  static const String _sessionKey = 'postermint_auth_session';

  Future<String?> readSession() => _storage.read(key: _sessionKey);

  Future<void> writeSession(String value) =>
      _storage.write(key: _sessionKey, value: value);

  Future<void> clearAll() => _storage.deleteAll();
}
