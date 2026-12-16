import '../../../core/network/api_client.dart';
import '../../authentication/data/models/auth_dtos.dart';

class AccountRepository {
  AccountRepository({required this._apiClient});
  final ApiClient _apiClient;

  Future<void> changeAuthenticatedPassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _apiClient.post(
      '/password/change',
      requiresAuth: true,
      body: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      },
    );
  }

  Future<TotpEnrollmentDto> startAuthenticatedTotpEnrollment() async {
    final data = await _apiClient.post(
      '/mfa/totp/enrollment',
      requiresAuth: true,
    );
    return TotpEnrollmentDto.fromJson(data);
  }

  Future<void> verifyAuthenticatedTotpEnrollment(String code) async {
    await _apiClient.post(
      '/mfa/totp/enrollment/verify',
      requiresAuth: true,
      body: {'code': code.trim()},
    );
  }
}