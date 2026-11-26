/// OTP purposes locked by HD01 §5 and HD04 §1.
class OtpPurpose {
  static const register = 'REGISTER';
  static const login = 'LOGIN';
}

/// Challenge returned by `/auth/register`, `/auth/login`, and `/auth/resend-otp`.
class OtpChallengeDto {
  final String challengeId;
  final String purpose;
  final String maskedEmail;
  final int expiresInSeconds;
  final int resendAfterSeconds;
  final DateTime issuedAt;

  const OtpChallengeDto({
    required this.challengeId,
    required this.purpose,
    required this.maskedEmail,
    required this.expiresInSeconds,
    required this.resendAfterSeconds,
    required this.issuedAt,
  });

  factory OtpChallengeDto.fromJson(
    Map<String, dynamic> json, {
    DateTime? issuedAt,
  }) =>
      OtpChallengeDto(
        challengeId: json['challenge_id'] as String,
        purpose: json['purpose'] as String,
        maskedEmail: json['masked_email'] as String,
        expiresInSeconds: (json['expires_in_seconds'] as num).toInt(),
        resendAfterSeconds: (json['resend_after_seconds'] as num).toInt(),
        issuedAt: issuedAt ?? DateTime.now().toUtc(),
      );
}

/// Authenticated user profile returned by `/auth/verify-otp`, `/users/me`, `/users/lookup`.
class AuthUserDto {
  final String id;
  final String email;
  final String displayName;

  const AuthUserDto({
    required this.id,
    required this.email,
    required this.displayName,
  });

  factory AuthUserDto.fromJson(Map<String, dynamic> json) => AuthUserDto(
        id: json['id'] as String,
        email: json['email'] as String,
        displayName: json['display_name'] as String,
      );
}

/// Session payload returned by `/auth/verify-otp` (HD04 §1.2).
class AuthSessionDto {
  final String accessToken;
  final String tokenType;
  final DateTime expiresAt;
  final AuthUserDto user;

  const AuthSessionDto({
    required this.accessToken,
    required this.tokenType,
    required this.expiresAt,
    required this.user,
  });

  factory AuthSessionDto.fromJson(Map<String, dynamic> json) => AuthSessionDto(
        accessToken: json['access_token'] as String,
        tokenType: (json['token_type'] as String?) ?? 'Bearer',
        expiresAt: DateTime.parse(json['expires_at'] as String),
        user: AuthUserDto.fromJson(json['user'] as Map<String, dynamic>),
      );
}
