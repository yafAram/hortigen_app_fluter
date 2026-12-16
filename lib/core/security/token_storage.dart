import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SessionCredentials {
  const SessionCredentials({
    required this.accessToken,
    this.refreshToken,
    this.sessionId,
    this.userId,
    this.userEmail,
  });

  final String accessToken;
  final String? refreshToken;
  final String? sessionId;
  final String? userId;
  final String? userEmail;
}

abstract interface class TokenStorage {
  Future<void> saveCredentials(SessionCredentials credentials);
  Future<String?> getAccessToken();
  Future<String?> getRefreshToken();
  Future<SessionCredentials?> getCredentials();
  Future<void> clearAll();
}

class NativeSecureTokenStorage implements TokenStorage {
  NativeSecureTokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(),
              wOptions: WindowsOptions(),
            );

  final FlutterSecureStorage _storage;
  static const _kAccessToken = 'hortigen_access_token';
  static const _kRefreshToken = 'hortigen_refresh_token';
  static const _kSessionId = 'hortigen_session_id';
  static const _kUserId = 'hortigen_user_id';
  static const _kUserEmail = 'hortigen_user_email';

  @override
  Future<void> saveCredentials(SessionCredentials credentials) async {
    await _storage.write(key: _kAccessToken, value: credentials.accessToken);
    if (credentials.refreshToken != null) {
      await _storage.write(key: _kRefreshToken, value: credentials.refreshToken);
    }
    if (credentials.sessionId != null) {
      await _storage.write(key: _kSessionId, value: credentials.sessionId);
    }
    if (credentials.userId != null) {
      await _storage.write(key: _kUserId, value: credentials.userId);
    }
    if (credentials.userEmail != null) {
      await _storage.write(key: _kUserEmail, value: credentials.userEmail);
    }
  }

  @override
  Future<String?> getAccessToken() => _storage.read(key: _kAccessToken);

  @override
  Future<String?> getRefreshToken() => _storage.read(key: _kRefreshToken);

  @override
  Future<SessionCredentials?> getCredentials() async {
    final accessToken = await getAccessToken();
    if (accessToken == null || accessToken.isEmpty) return null;
    return SessionCredentials(
      accessToken: accessToken,
      refreshToken: await getRefreshToken(),
      sessionId: await _storage.read(key: _kSessionId),
      userId: await _storage.read(key: _kUserId),
      userEmail: await _storage.read(key: _kUserEmail),
    );
  }

  @override
  Future<void> clearAll() => _storage.deleteAll();
}

class WebMemoryTokenStorage implements TokenStorage {
  SessionCredentials? _inMemory;

  @override
  Future<void> saveCredentials(SessionCredentials credentials) async {
    _inMemory = credentials;
  }

  @override
  Future<String?> getAccessToken() async => _inMemory?.accessToken;

  @override
  Future<String?> getRefreshToken() async => null;

  @override
  Future<SessionCredentials?> getCredentials() async => _inMemory;

  @override
  Future<void> clearAll() async {
    _inMemory = null;
  }
}