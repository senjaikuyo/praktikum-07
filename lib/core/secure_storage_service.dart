import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  static const _tokenKey = 'jwt_access_token';
  static const _userKey = 'authenticated_username';

  // Menggunakan enkripsi Android Keystore (AES-GCM + RSA) & iOS Keychain
  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  Future<void> saveSession({
    required String token,
    required String username,
  }) async {
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _userKey, value: username);
  }

  Future<String?> getToken() async => await _storage.read(key: _tokenKey);

  Future<String?> getUsername() async => await _storage.read(key: _userKey);

  Future<void> clearSession() async => await _storage.deleteAll();
}
