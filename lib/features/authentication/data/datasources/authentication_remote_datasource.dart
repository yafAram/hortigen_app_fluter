
import '../../../../app/config/app_config.dart';
import '../../../../core/network/api_client.dart';
import '../models/auth_dtos.dart';

class AuthenticationRemoteDataSource {
  AuthenticationRemoteDataSource({required this._apiClient});

  final ApiClient _apiClient;

  Future<LoginChallengeDto> login({
    required String email,
    required String password,
  }) async {
    final data = await _apiClient.post(
      '/identity/login',
      requiresAuth: false,
      body: {
        'email': email.trim(),
        'password': password,
      },
    );

    return LoginChallengeDto.fromJson(data);
  }

  Future<LoginChallengeDto?> changePasswordWithChallenge({
    required String challengeToken,
    required String newPassword,
  }) async {
    final data = await _apiClient.post(
      '/identity/password/change',
      requiresAuth: false,
      body: {
        'challengeToken': challengeToken,
        'newPassword': newPassword,
      },
    );

    if (data['challengeToken'] != null) {
      return LoginChallengeDto.fromJson(data);
    }

    return null;
  }

  Future<TotpEnrollmentDto> startTotpEnrollment({
    required String challengeToken,
  }) async {
    final data = await _apiClient.post(
      '/identity/mfa/totp/enrollment',
      requiresAuth: false,
      body: {
        'challengeToken': challengeToken,
      },
    );

    return TotpEnrollmentDto.fromJson(data);
  }

  Future<void> verifyTotpEnrollment({
    required String challengeToken,
    required String code,
  }) async {
    await _apiClient.post(
      '/identity/mfa/totp/enrollment/verify',
      requiresAuth: false,
      body: {
        'challengeToken': challengeToken,
        'code': code.trim(),
      },
    );
  }

  Future<AuthSessionDto> verifyLoginTotp({
    required String challengeToken,
    required String code,
  }) async {
    final endpoint = AppConfig.isWebClient
        ? '/identity/mfa/totp/login/verify'
        : '/identity/mfa/totp/login/verify/mobile';

    final data = await _apiClient.post(
      endpoint,
      requiresAuth: false,
      body: {
        'challengeToken': challengeToken,
        'code': code.trim(),
      },
    );

    return AuthSessionDto.fromJson(data);
  }

  Future<void> logout() async {
    await _apiClient.post(
      '/identity/session/logout',
      requiresAuth: true,
    );
  }
}
