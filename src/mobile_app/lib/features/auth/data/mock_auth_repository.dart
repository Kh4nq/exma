import '../../../core/network/api_error.dart';
import '../../bills/data/bill_fixtures.dart';
import '../domain/auth_models.dart';
import '../domain/auth_repository.dart';

/// In-memory [AuthRepository] enabled only when `EXMA_DEMO_MOCK=true` so the
/// standalone Web/Desktop demo supports full Login, Register, 6-digit OTP, and
/// account switching (`An`, `Bình`, `Chi`, `Mai`) without a backend container.
class MockAuthRepository implements AuthRepository {
  static const String maiId = '01930000-0000-7000-8000-000000000004';

  final Map<String, AuthUserDto> _usersByEmail = {
    'an@example.com': const AuthUserDto(
      id: BillFixtures.an,
      email: 'an@example.com',
      displayName: 'An',
    ),
    'binh@example.com': const AuthUserDto(
      id: BillFixtures.binh,
      email: 'binh@example.com',
      displayName: 'Bình',
    ),
    'chi@example.com': const AuthUserDto(
      id: BillFixtures.chi,
      email: 'chi@example.com',
      displayName: 'Chi',
    ),
    'mai@example.com': const AuthUserDto(
      id: maiId,
      email: 'mai@example.com',
      displayName: 'Mai',
    ),
  };

  final Map<String, ({AuthUserDto user, String purpose})> _challenges = {};
  AuthUserDto _currentUser = const AuthUserDto(
    id: BillFixtures.an,
    email: 'an@example.com',
    displayName: 'An',
  );
  int _sequence = 1;

  AuthUserDto _resolveOrCreateUser(String email, {String? preferredName}) {
    final normalized = email.trim().toLowerCase();
    final existing = _usersByEmail[normalized];
    if (existing != null) return existing;

    final localPart = normalized.split('@').first;
    final cleanName = preferredName?.trim();
    final displayName = (cleanName != null && cleanName.isNotEmpty)
        ? cleanName
        : (localPart.isEmpty
            ? 'Người dùng'
            : '${localPart[0].toUpperCase()}${localPart.substring(1)}');
    final created = AuthUserDto(
      id: '01930000-0000-7000-8099-${(_sequence + 10).toString().padLeft(12, '0')}',
      email: normalized,
      displayName: displayName,
    );
    _usersByEmail[normalized] = created;
    return created;
  }

  static String _maskEmail(String email) {
    final parts = email.trim().split('@');
    if (parts.length != 2 || parts[0].isEmpty) return email.trim();
    final local = parts[0];
    final prefix = local.length <= 2 ? local[0] : local.substring(0, 2);
    return '$prefix***@${parts[1]}';
  }

  OtpChallengeDto _issueChallenge({
    required AuthUserDto user,
    required String purpose,
  }) {
    final challengeId = 'demo_otp_${_sequence++}';
    _challenges[challengeId] = (user: user, purpose: purpose);
    return OtpChallengeDto(
      challengeId: challengeId,
      purpose: purpose,
      maskedEmail: _maskEmail(user.email),
      expiresInSeconds: 300,
      resendAfterSeconds: 30,
      issuedAt: DateTime.now().toUtc(),
    );
  }

  @override
  Future<OtpChallengeDto> register({
    required String displayName,
    required String email,
    required String password,
  }) async {
    final user = _resolveOrCreateUser(email, preferredName: displayName);
    return _issueChallenge(user: user, purpose: OtpPurpose.register);
  }

  @override
  Future<LoginResultDto> login({
    required String email,
    required String password,
    String? deviceId,
  }) async {
    final user = _resolveOrCreateUser(email);
    return LoginResultDto(
      otpRequired: true,
      challenge: _issueChallenge(user: user, purpose: OtpPurpose.login),
    );
  }

  @override
  Future<AuthSessionDto> verifyOtp({
    required String challengeId,
    required String purpose,
    required String code,
    String? deviceId,
  }) async {
    if (code.trim() == '000000') {
      throw const ApiError(
        statusCode: 400,
        code: 'INVALID_OTP',
        message: 'Mã xác thực không chính xác.',
      );
    }
    final pending = _challenges[challengeId];
    final user = pending?.user ?? _currentUser;
    _currentUser = user;
    return AuthSessionDto(
      accessToken: 'demo_jwt_${user.id}',
      refreshToken: 'demo_refresh_${user.id}',
      tokenType: 'Bearer',
      expiresAt: DateTime.now().toUtc().add(const Duration(days: 7)),
      user: user,
    );
  }

  @override
  Future<OtpChallengeDto> resendOtp({required String challengeId}) async {
    final pending = _challenges[challengeId];
    final user = pending?.user ?? _currentUser;
    final purpose = pending?.purpose ?? OtpPurpose.login;
    return _issueChallenge(user: user, purpose: purpose);
  }

  @override
  Future<AuthUserDto> getCurrentUser() async => _currentUser;

  @override
  Future<AuthUserDto> lookupUserByEmail(String email) async {
    final normalized = email.trim().toLowerCase();
    final found = _usersByEmail[normalized];
    if (found == null) {
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Chưa tìm thấy tài khoản đã xác minh với email này.',
      );
    }
    return found;
  }

  @override
  Future<void> logout({String? refreshToken}) async {}
}
