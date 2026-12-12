import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../application/auth_controller.dart';

/// Registration screen (step 1 -> 6-digit email OTP, Figma `UI-02` / HD04 §1.1).
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final ok = await ref.read(authControllerProvider.notifier).register(
          displayName: _nameController.text,
          email: _emailController.text,
          password: _passwordController.text,
          confirmPassword: _confirmPasswordController.text,
        );
    if (ok && mounted) {
      context.go('/verify-otp');
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);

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
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Tooltip(
                            message: 'Quay lại',
                            child: InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: authState.isLoading
                                  ? null
                                  : () {
                                      ref
                                          .read(authControllerProvider.notifier)
                                          .clearError();
                                      context.go('/login');
                                    },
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
                          const SizedBox(height: 10),
                          const Text(
                            'Tạo tài khoản',
                            style: TextStyle(
                              fontSize: 26.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.45,
                              color: ExmaColors.pastelInk,
                            ),
                          ),
                          const SizedBox(height: 3),
                          const Text(
                            'Dùng nhóm và lưu hóa đơn trên các thiết bị.',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: ExmaColors.mutedInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ExmaCalloutCard(
                              key: const Key('register-gt04-card'),
                              backgroundColor: ExmaColors.pastel,
                              child: const Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.info_outline_rounded,
                                    size: 20,
                                    color: ExmaColors.olive,
                                  ),
                                  SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Lưu ý: Dữ liệu ở chế độ Khách được lưu riêng trên thiết bị này và không tự động gộp vào tài khoản mới.',
                                      style: TextStyle(
                                        fontSize: 13,
                                        height: 1.38,
                                        color: ExmaColors.pastelInk,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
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
                              child: TextField(
                                key: const Key('register-name'),
                                controller: _nameController,
                                textInputAction: TextInputAction.next,
                                decoration: exmaEmbeddedDecoration(
                                  labelText: 'Tên hiển thị',
                                  hintText: 'Minh',
                                  errorText:
                                      authState.fieldErrors['display_name'],
                                ),
                              ),
                            ),
                            ExmaFieldCard(
                              child: TextField(
                                key: const Key('register-email'),
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                decoration: exmaEmbeddedDecoration(
                                  labelText: 'Email',
                                  hintText: 'ban@example.com',
                                  errorText: authState.fieldErrors['email'],
                                ),
                              ),
                            ),
                            ExmaFieldCard(
                              child: TextField(
                                key: const Key('register-password'),
                                controller: _passwordController,
                                obscureText: _obscurePassword,
                                textInputAction: TextInputAction.next,
                                decoration: exmaEmbeddedDecoration(
                                  labelText: 'Mật khẩu (tối thiểu 8 ký tự)',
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
                            ExmaFieldCard(
                              child: TextField(
                                key: const Key('register-confirm-password'),
                                controller: _confirmPasswordController,
                                obscureText: _obscureConfirmPassword,
                                textInputAction: TextInputAction.done,
                                onSubmitted: (_) =>
                                    authState.isLoading ? null : _submit(),
                                decoration: exmaEmbeddedDecoration(
                                  labelText: 'Xác nhận mật khẩu',
                                  hintText: '••••••••',
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscureConfirmPassword
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      color: ExmaColors.mutedInk,
                                    ),
                                    onPressed: () => setState(() =>
                                        _obscureConfirmPassword =
                                            !_obscureConfirmPassword),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FilledButton(
                            key: const Key('register-submit'),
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
                                : const Text('Tạo tài khoản'),
                          ),
                          const SizedBox(height: 6),
                          TextButton(
                            key: const Key('register-to-login'),
                            onPressed: authState.isLoading
                                ? null
                                : () {
                                    ref
                                        .read(authControllerProvider.notifier)
                                        .clearError();
                                    context.go('/login');
                                  },
                            child: const Text('Đã có tài khoản? Đăng nhập'),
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
