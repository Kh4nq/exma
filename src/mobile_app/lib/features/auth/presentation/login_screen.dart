import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme.dart';
import '../../../core/session/session_state.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../application/auth_controller.dart';

/// Login screen matching Figma `UI-01` (step 1: email + password -> 6-digit email OTP).
/// Google SSO and Forgot Password remain out of MVP scope (MR-06).
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final ok = await ref.read(authControllerProvider.notifier).login(
          email: _emailController.text,
          password: _passwordController.text,
        );
    if (ok && mounted) {
      if (ref.read(authControllerProvider).pendingChallenge != null) {
        context.go('/verify-otp');
      } else if (ref.read(sessionProvider).isAuthenticated) {
        context.go('/home');
      }
    }
  }

  void _enterGuestMode() {
    ref.read(authControllerProvider.notifier).continueAsGuest();
    context.go('/guest-home');
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final isDemo = ref.watch(demoModeProvider);
    final router = GoRouter.maybeOf(context);
    final canPopRoute =
        Navigator.of(context).canPop() || (router?.canPop() ?? false);

    return Scaffold(
      backgroundColor: ExmaColors.cream,
      body: Stack(
        children: [
          const ExmaWaveBackground(),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
                  children: [
                    if (canPopRoute) ...[
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Tooltip(
                          message:
                              MaterialLocalizations.of(context).backButtonTooltip,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () => popOrGo(context, '/guest-home'),
                            child: Padding(
                              padding: const EdgeInsets.only(
                                right: 6,
                                top: 2,
                                bottom: 2,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: ExmaColors.pastel,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: ExmaColors.calloutBorder,
                                      ),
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
                      ),
                      const SizedBox(height: 12),
                    ],
                    // Dark olive brand banner matching Figma UI-01
                    Container(
                      padding: const EdgeInsets.fromLTRB(22, 20, 18, 20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [ExmaColors.oliveDark, ExmaColors.olive],
                        ),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: ExmaColors.olive.withValues(alpha: 0.18),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'ExMa',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 32,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.6,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Chia tiền theo từng món.',
                                  style: TextStyle(
                                    color: Color(0xFFDCE3C8),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: 12),
                          ExmaReceiptHeroIllustration(
                            key: Key('login-hero-illustration'),
                            size: 78,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (authState.sessionExpiredNotice) ...[
                      ExmaCalloutCard(
                        backgroundColor: ExmaColors.dangerBg,
                        borderColor: ExmaColors.dangerInk.withValues(alpha: 0.25),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              size: 20,
                              color: ExmaColors.dangerInk,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                authState.errorMessage ??
                                    'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
                                style: const TextStyle(
                                  color: ExmaColors.dangerInk,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                    ],
                    // Main white rounded login card
                    Container(
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: ExmaColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Đăng nhập ExMa',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                              color: ExmaColors.pastelInk,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Dùng email để vào tài khoản của bạn.',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: ExmaColors.mutedInk,
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (!authState.sessionExpiredNotice &&
                              authState.errorMessage != null) ...[
                            ExmaCalloutCard(
                              backgroundColor: ExmaColors.dangerBg,
                              borderColor:
                                  ExmaColors.dangerInk.withValues(alpha: 0.25),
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
                            const SizedBox(height: 6),
                          ],
                          ExmaFieldCard(
                            backgroundColor: ExmaColors.cream,
                            child: TextField(
                              key: const Key('login-email'),
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              decoration: exmaEmbeddedDecoration(
                                labelText: 'Email',
                                hintText: 'an@example.com',
                                errorText: authState.fieldErrors['email'],
                              ),
                            ),
                          ),
                          ExmaFieldCard(
                            backgroundColor: ExmaColors.cream,
                            child: TextField(
                              key: const Key('login-password'),
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) =>
                                  authState.isLoading ? null : _submit(),
                              decoration: exmaEmbeddedDecoration(
                                labelText: 'Mật khẩu',
                                hintText: '••••••••',
                                errorText: authState.fieldErrors['password'],
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    color: ExmaColors.mutedInk,
                                  ),
                                  onPressed: () => setState(() =>
                                      _obscurePassword = !_obscurePassword),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          FilledButton(
                            key: const Key('login-submit'),
                            onPressed: authState.isLoading ? null : _submit,
                            child: authState.isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text('Đăng nhập'),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            key: const Key('login-to-register'),
                            onPressed: authState.isLoading
                                ? null
                                : () {
                                    ref
                                        .read(authControllerProvider.notifier)
                                        .clearError();
                                    context.go('/register');
                                  },
                            child: const Text('Chưa có tài khoản? Đăng ký'),
                          ),
                        ],
                      ),
                    ),
                    if (isDemo) ...[
                      const SizedBox(height: 12),
                      ExmaCalloutCard(
                        title: 'Chế độ xem thử nhanh (Demo)',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Chạm để điền nhanh email (OTP thử nghiệm: 123456):',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: ExmaColors.mutedInk,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final account in const [
                                  ('An', 'an@example.com'),
                                  ('Bình', 'binh@example.com'),
                                  ('Chi', 'chi@example.com'),
                                  ('Mai', 'mai@example.com'),
                                ])
                                  ActionChip(
                                    label: Text(account.$1),
                                    onPressed: () {
                                      _emailController.text = account.$2;
                                      _passwordController.text =
                                          'Password123!';
                                    },
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    ExmaSecondaryPillButton(
                      key: const Key('login-guest-mode'),
                      onPressed: authState.isLoading ? null : _enterGuestMode,
                      icon: const Icon(Icons.explore_outlined, size: 18),
                      child: const Text('Dùng thử không cần tài khoản'),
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
