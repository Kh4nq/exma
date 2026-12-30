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

/// Session payload returned by `/auth/verify-otp`, `/auth/refresh`, and trusted
/// `/auth/login` (`otp_required: false`) responses (HD04 §1.2, BE13).
class AuthSessionDto {
  final String accessToken;
  final String? refreshToken;
  final String tokenType;
  final DateTime expiresAt;
  final AuthUserDto user;

  const AuthSessionDto({
    required this.accessToken,
    this.refreshToken,
    required this.tokenType,
    required this.expiresAt,
    required this.user,
  });

  factory AuthSessionDto.fromJson(Map<String, dynamic> json) => AuthSessionDto(
        accessToken: json['access_token'] as String,
        refreshToken: json['refresh_token'] as String?,
        tokenType: (json['token_type'] as String?) ?? 'Bearer',
        expiresAt: DateTime.parse(json['expires_at'] as String),
        user: AuthUserDto.fromJson(json['user'] as Map<String, dynamic>),
      );
}

/// Discriminated response returned by `POST /auth/login` (BE13):
/// - `otpRequired == true`: challenge is populated and OTP verification is required.
/// - `otpRequired == false`: session is populated for a trusted device.
class LoginResultDto {
  final bool otpRequired;
  final OtpChallengeDto? challenge;
  final AuthSessionDto? session;

  const LoginResultDto({
    required this.otpRequired,
    this.challenge,
    this.session,
  });

  factory LoginResultDto.fromJson(
    Map<String, dynamic> json, {
    DateTime? issuedAt,
  }) {
    final otpRequired = json['otp_required'] is bool
        ? json['otp_required'] as bool
        : json['access_token'] == null;
    if (!otpRequired) {
      return LoginResultDto(
        otpRequired: false,
        session: AuthSessionDto.fromJson(json),
      );
    }
    final challengeJson = json['challenge'] is Map<String, dynamic>
        ? json['challenge'] as Map<String, dynamic>
        : json;
    return LoginResultDto(
      otpRequired: true,
      challenge: OtpChallengeDto.fromJson(challengeJson, issuedAt: issuedAt),
    );
  }
}
