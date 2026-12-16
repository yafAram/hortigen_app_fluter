enum ChallengeType {
  passwordChangeRequired,
  mfaEnrollment,
  loginMfa,
  unknown;

  static ChallengeType fromString(String? raw) {
    return switch (raw?.toUpperCase()) {
      'PASSWORD_CHANGE_REQUIRED' || 'CHANGE_PASSWORD' => ChallengeType.passwordChangeRequired,
      'MFA_ENROLLMENT' => ChallengeType.mfaEnrollment,
      'LOGIN_MFA' => ChallengeType.loginMfa,
      _ => ChallengeType.unknown,
    };
  }
}

class LoginChallengeDto {
  const LoginChallengeDto({
    required this.challengeId,
    required this.challengeType,
    required this.challengeToken,
    required this.expiresAtUtc,
  });

  final String challengeId;
  final ChallengeType challengeType;
  final String challengeToken;
  final DateTime? expiresAtUtc;

  factory LoginChallengeDto.fromJson(Map<String, dynamic> json) {
    return LoginChallengeDto(
      challengeId: json['challengeId']?.toString() ?? '',
      challengeType: ChallengeType.fromString(json['challengeType']?.toString()),
      challengeToken: json['challengeToken']?.toString() ?? '',
      expiresAtUtc: DateTime.tryParse(json['expiresAtUtc']?.toString() ?? ''),
    );
  }
}

class TotpEnrollmentDto {
  const TotpEnrollmentDto({
    required this.mfaMethodId,
    required this.secret,
    required this.provisioningUri,
    required this.expiresInSeconds,
  });

  final String mfaMethodId;
  final String secret;
  final String provisioningUri;
  final int expiresInSeconds;

  factory TotpEnrollmentDto.fromJson(Map<String, dynamic> json) {
    return TotpEnrollmentDto(
      mfaMethodId: json['mfaMethodId']?.toString() ?? '',
      secret: json['secret']?.toString() ?? '',
      provisioningUri: json['provisioningUri']?.toString() ?? '',
      expiresInSeconds: (json['expiresInSeconds'] as num?)?.toInt() ?? 300,
    );
  }
}

class AuthSessionDto {
  const AuthSessionDto({
    required this.userId,
    required this.sessionId,
    required this.accessToken,
    this.refreshToken,
  });

  final String userId;
  final String sessionId;
  final String accessToken;
  final String? refreshToken;

  factory AuthSessionDto.fromJson(Map<String, dynamic> json) {
    return AuthSessionDto(
      userId: json['userId']?.toString() ?? '',
      sessionId: json['sessionId']?.toString() ?? '',
      accessToken: json['accessToken']?.toString() ?? '',
      refreshToken: json['refreshToken']?.toString(),
    );
  }
}