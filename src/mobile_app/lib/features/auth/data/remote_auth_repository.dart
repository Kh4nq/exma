import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import '../domain/auth_models.dart';
import '../domain/auth_repository.dart';

/// REST implementation of [AuthRepository] backed by DP2's [ApiClient] (HD04 §1).
class RemoteAuthRepository implements AuthRepository {
  final ApiClient _client;

  const RemoteAuthRepository(this._client);

  @override
  Future<OtpChallengeDto> register({
    required String displayName,
    required String email,
    required String password,
  }) async {
    final res = await _client.post(
      '/auth/register',
      body: {
        'display_name': displayName.trim(),
        'email': email.trim(),
        'password': password,
      },
      includeAuth: false,
    );
    return OtpChallengeDto.fromJson(res.data, issuedAt: res.serverTime);
  }

  @override
  Future<LoginResultDto> login({
    required String email,
    required String password,
    String? deviceId,
  }) async {
    final trimmedDeviceId = deviceId?.trim();
    final res = await _client.post(
      '/auth/login',
      body: {
        'email': email.trim(),
        'password': password,
        if (trimmedDeviceId != null && trimmedDeviceId.isNotEmpty)
          'device_id': trimmedDeviceId,
      },
      includeAuth: false,
    );
    return LoginResultDto.fromJson(res.data, issuedAt: res.serverTime);
  }

  @override
  Future<AuthSessionDto> verifyOtp({
    required String challengeId,
    required String purpose,
    required String code,
    String? deviceId,
  }) async {
    final trimmedDeviceId = deviceId?.trim();
    final res = await _client.post(
      '/auth/verify-otp',
      body: {
        'challenge_id': challengeId,
        'purpose': purpose,
        'code': code.trim(),
        if (trimmedDeviceId != null && trimmedDeviceId.isNotEmpty)
          'device_id': trimmedDeviceId,
      },
      includeAuth: false,
    );
    return AuthSessionDto.fromJson(res.data);
  }

  @override
  Future<OtpChallengeDto> resendOtp({required String challengeId}) async {
    final res = await _client.post(
      '/auth/resend-otp',
      body: {'challenge_id': challengeId},
      includeAuth: false,
    );
    return OtpChallengeDto.fromJson(res.data, issuedAt: res.serverTime);
  }

  @override
  Future<AuthUserDto> getCurrentUser() async {
    final res = await _client.get('/users/me');
    return AuthUserDto.fromJson(res.data);
  }

  @override
  Future<AuthUserDto> lookupUserByEmail(String email) async {
    final res = await _client.get(
      '/users/lookup',
      queryParameters: {'email': email.trim()},
    );
    return AuthUserDto.fromJson(res.data);
  }

  @override
  Future<void> logout({String? refreshToken}) async {
    final trimmedRefresh = refreshToken?.trim();
    try {
      await _client.post(
        '/auth/logout',
        body: (trimmedRefresh != null && trimmedRefresh.isNotEmpty)
            ? {'refresh_token': trimmedRefresh}
            : null,
      );
    } on ApiError {
      // Best-effort: local logout always succeeds even when token expired or offline.
    } on NetworkUncertainException {
      // Best-effort: ignore network uncertainty on logout.
    }
  }
}
