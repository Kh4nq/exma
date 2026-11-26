import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../application/auth_controller.dart';
import '../domain/auth_models.dart';

/// 6-digit email OTP verification screen with expiry & resend cooldown timers (HD04 §1.2).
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
      setState(() {
        _expiresRemaining =
            (challenge.expiresInSeconds - elapsed).clamp(0, challenge.expiresInSeconds);
        _resendRemaining =
            (challenge.resendAfterSeconds - elapsed).clamp(0, challenge.resendAfterSeconds);
      });
    });
  }

  Future<void> _submit() async {
    final ok = await ref
        .read(authControllerProvider.notifier)
        .verifyOtp(_otpController.text);
    if (ok && mounted) {
      context.go('/bills');
    }
  }

  Future<void> _resend() async {
    final ok = await ref.read(authControllerProvider.notifier).resendOtp();
    if (ok && mounted) {
      _otpController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final challenge = authState.pendingChallenge;
    _syncTimers(challenge);
    final scheme = Theme.of(context).colorScheme;

    if (challenge == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Xác minh OTP')),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Chưa có phiên xác minh OTP đang hoạt động.'),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => context.go('/login'),
                child: const Text('Quay lại đăng nhập'),
              ),
            ],
          ),
        ),
      );
    }

    final isExpired = _expiresRemaining <= 0;
    final canResend = _resendRemaining <= 0 && !authState.isLoading;

    return Scaffold(
      appBar: AppBar(title: const Text('Xác minh email')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              'Nhập mã 6 chữ số',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Mã đã được gửi tới ${challenge.maskedEmail}.',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            if (authState.errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.errorContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  authState.errorMessage!,
                  style: TextStyle(color: scheme.onErrorContainer),
                ),
              ),
              const SizedBox(height: 16),
            ],
            TextField(
              key: const Key('otp-code'),
              controller: _otpController,
              onChanged: (_) =>
                  ref.read(authControllerProvider.notifier).clearError(),
              keyboardType: TextInputType.number,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                letterSpacing: 8,
              ),
              decoration: const InputDecoration(
                labelText: 'Mã OTP 6 số',
                counterText: '',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isExpired
                  ? 'Mã OTP đã hết hạn. Vui lòng gửi lại mã mới.'
                  : 'Hết hạn sau: ${_expiresRemaining}s',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: isExpired ? scheme.error : scheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('otp-submit'),
              onPressed: (authState.isLoading || isExpired) ? null : _submit,
              child: authState.isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Xác nhận'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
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
    );
  }
}
