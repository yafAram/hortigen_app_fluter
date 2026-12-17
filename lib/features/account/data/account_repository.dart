import '../../../core/network/api_client.dart';
import '../../authentication/data/models/auth_dtos.dart';

/// Thin client for the first-access challenge endpoints supported by Auth 0.4.1.
/// These operations are not available as authenticated account-management APIs.
class AccountRepository {
  AccountRepository({required this._apiClient});

  final ApiClient _apiClient;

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
      body: {'challengeToken': challengeToken},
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
}
