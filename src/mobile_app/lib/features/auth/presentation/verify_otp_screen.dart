import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../application/auth_controller.dart';
import '../domain/auth_models.dart';

/// 6-digit email OTP verification screen with expiry & resend cooldown timers
/// matching Figma `UI-41` (HD04 §1.2).
class VerifyOtpScreen extends ConsumerStatefulWidget {
  const VerifyOtpScreen({super.key});

  @override
  ConsumerState<VerifyOtpScreen> createState() => _VerifyOtpScreenState();
}

class _VerifyOtpScreenState extends ConsumerState<VerifyOtpScreen> {
  final _otpController = TextEditingController();
  Timer? _timer;
  String? _trackedChallengeId;
  DateTime? _challengeReceivedAt;
  int _expiresRemaining = 0;
  int _resendRemaining = 0;

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  void _syncTimers(OtpChallengeDto? challenge) {
    if (challenge == null || challenge.challengeId == _trackedChallengeId) {
      return;
    }
    _trackedChallengeId = challenge.challengeId;
    _challengeReceivedAt = DateTime.now();
    _expiresRemaining = challenge.expiresInSeconds;
    _resendRemaining = challenge.resendAfterSeconds;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _challengeReceivedAt == null) return;
      final elapsed = DateTime.now().difference(_challengeReceivedAt!).inSeconds;
      final nextExp = (challenge.expiresInSeconds - elapsed)
          .clamp(0, challenge.expiresInSeconds);
      final nextResend = (challenge.resendAfterSeconds - elapsed)
          .clamp(0, challenge.resendAfterSeconds);
      setState(() {
        _expiresRemaining = nextExp;
        _resendRemaining = nextResend;
      });
      if (nextExp == 0 && nextResend == 0) {
        _timer?.cancel();
      }
    });
  }

  Future<void> _submit() async {
    final ok = await ref
        .read(authControllerProvider.notifier)
        .verifyOtp(_otpController.text);
    if (ok && mounted) {
      context.go('/home');
    }
  }

  Future<void> _resend() async {
    final ok = await ref.read(authControllerProvider.notifier).resendOtp();
    if (!mounted) return;
    if (ok) {
      _otpController.clear();
    } else if (ref.read(authControllerProvider).errorCode ==
        'EMAIL_DELIVERY_FAILED') {
      // Allow immediate retry when the email gateway failed before locking cooldown.
      setState(() => _resendRemaining = 0);
    }
  }

  Widget _buildBackHeader(
    BuildContext context, {
    required String title,
    String? subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Tooltip(
            message: 'Quay lại',
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () => context.go('/login'),
              child: Padding(
                padding: const EdgeInsets.only(right: 6, top: 2, bottom: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: ExmaColors.pastel,
                        shape: BoxShape.circle,
                        border: Border.all(color: ExmaColors.calloutBorder),
                      ),
                      child: const Icon(
                        Icons.arrow_back_rounded,
                        size: 20,
                        color: ExmaColors.olive,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'Quay lại',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: ExmaColors.olive,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              fontSize: 26.5,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.45,
              color: ExmaColors.pastelInk,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 13.5,
                color: ExmaColors.mutedInk,
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final isDemo = ref.watch(demoModeProvider);
    final challenge = authState.pendingChallenge;
    _syncTimers(challenge);

    if (challenge == null) {
      return Scaffold(
        backgroundColor: ExmaColors.cream,
        body: Stack(
          children: [
            const ExmaWaveBackground(),
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildBackHeader(
                        context,
                        title: 'Xác minh OTP',
                        subtitle: 'Chưa có phiên xác minh OTP đang hoạt động.',
                      ),
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                          children: const [
                            ExmaCalloutCard(
                              child: Row(
                                children: [
                                  ExmaBadgeIcon(Icons.mark_email_read_outlined),
                                  SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      'Vui lòng quay lại màn hình đăng nhập hoặc đăng ký để nhận mã OTP 6 chữ số.',
                                      style: TextStyle(
                                        color: ExmaColors.pastelInk,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                        child: FilledButton(
                          onPressed: () => context.go('/login'),
                          child: const Text('Quay lại đăng nhập'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final isExpired = _expiresRemaining <= 0;
    final canResend = (_resendRemaining <= 0 ||
            authState.errorCode == 'EMAIL_DELIVERY_FAILED') &&
        !authState.isLoading;

    return Scaffold(
      backgroundColor: ExmaColors.cream,
      body: Stack(
        children: [
          const ExmaWaveBackground(),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildBackHeader(
                      context,
                      title: 'Nhập mã 6 chữ số',
                      subtitle: 'Mã đã được gửi tới ${challenge.maskedEmail}.',
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                        children: [
                          if (authState.errorMessage != null) ...[
                            ExmaCalloutCard(
                              backgroundColor: ExmaColors.dangerBg,
                              borderColor: ExmaColors.dangerInk
                                  .withValues(alpha: 0.25),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    size: 18,
                                    color: ExmaColors.dangerInk,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      authState.errorMessage!,
                                      style: const TextStyle(
                                        color: ExmaColors.dangerInk,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                          ],
                          ExmaFieldCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Email nhận mã',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: ExmaColors.oliveSoft,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  challenge.maskedEmail,
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w600,
                                    color: ExmaColors.pastelInk,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ExmaFieldCard(
                            child: TextField(
                              key: const Key('otp-code'),
                              controller: _otpController,
                              onChanged: (_) => ref
                                  .read(authControllerProvider.notifier)
                                  .clearError(),
                              keyboardType: TextInputType.number,
                              maxLength: 6,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly
                              ],
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 8,
                                color: ExmaColors.pastelInk,
                              ),
                              decoration: exmaEmbeddedDecoration(
                                labelText: 'Mã OTP 6 số',
                                hintText: '000000',
                              ).copyWith(counterText: ''),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Text(
                              isExpired
                                  ? 'Mã OTP đã hết hạn. Vui lòng gửi lại mã mới.'
                                  : 'Hết hạn sau: ${_expiresRemaining}s',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: isExpired
                                    ? ExmaColors.dangerInk
                                    : ExmaColors.mutedInk,
                              ),
                            ),
                          ),
                          if (isDemo) ...[
                            const SizedBox(height: 12),
                            const ExmaCalloutCard(
                              child: Text(
                                'Chế độ xem thử: nhập bất kỳ mã 6 chữ số (ví dụ 123456) để đăng nhập ngay.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: ExmaColors.pastelInk,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FilledButton(
                            key: const Key('otp-submit'),
                            onPressed: (authState.isLoading || isExpired)
                                ? null
                                : _submit,
                            child: authState.isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text('Xác nhận'),
                          ),
                          const SizedBox(height: 10),
                          ExmaSecondaryPillButton(
                            key: const Key('otp-resend'),
                            onPressed: canResend ? _resend : null,
                            child: Text(
                              canResend
                                  ? 'Gửi lại mã'
                                  : 'Gửi lại mã (${_resendRemaining}s)',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
