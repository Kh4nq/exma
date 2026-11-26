import 'auth_models.dart';

/// Authentication repository contract matching HD04 §1.
abstract class AuthRepository {
  Future<OtpChallengeDto> register({
    required String displayName,
    required String email,
    required String password,
  });

  Future<OtpChallengeDto> login({
    required String email,
    required String password,
  });

  Future<AuthSessionDto> verifyOtp({
    required String challengeId,
    required String purpose,
    required String code,
  });

  Future<OtpChallengeDto> resendOtp({required String challengeId});

  Future<AuthUserDto> getCurrentUser();

  Future<AuthUserDto> lookupUserByEmail(String email);

  /// Best-effort server logout to clear FCM token when online; never blocks local logout.
  Future<void> logout();
}
