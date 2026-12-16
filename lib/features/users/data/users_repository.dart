import '../../../core/network/api_client.dart';

class CreatedUserResult {
  const CreatedUserResult({
    required this.userId,
    required this.email,
    required this.displayName,
    required this.status,
  });

  final String userId;
  final String email;
  final String displayName;
  final String status;

  factory CreatedUserResult.fromJson(Map<String, dynamic> json) {
    return CreatedUserResult(
      userId: json['userId']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      displayName: json['displayName']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
    );
  }
}

class UsersRepository {
  UsersRepository({required this._apiClient});
  final ApiClient _apiClient;

  /// POST /users (Solo email, displayName y temporaryPassword - Regla 3.5)
  Future<CreatedUserResult> createUser({
    required String email,
    required String displayName,
    required String temporaryPassword,
  }) async {
    final data = await _apiClient.post(
      '/identity/users',
      requiresAuth: true,
      body: {
        'email': email.trim(),
        'displayName': displayName.trim(),
        'temporaryPassword': temporaryPassword,
      },
    );
    return CreatedUserResult.fromJson(data);
  }
}