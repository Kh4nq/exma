import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme.dart';
import '../../bills/presentation/bill_widgets.dart';

/// Shown when a Guest Offline user tries to access an account-only route
/// (Figma `UI-59`).
class GuestRequireLoginScreen extends StatelessWidget {
  const GuestRequireLoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Tooltip(
                          message: 'Quay lại',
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
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(color: ExmaColors.border),
                              ),
                              child: const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Center(
                                    child: ExmaGhostMascot(
                                      key: Key('guest-require-login-mascot'),
                                      size: 80,
                                    ),
                                  ),
                                  SizedBox(height: 12),
                                  Text(
                                    'Tính năng này cần tài khoản',
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.3,
                                      color: ExmaColors.pastelInk,
                                    ),
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    'Nhóm, khai phần, công nợ và tất toán chỉ khả dụng khi bạn đăng nhập tài khoản ExMa. Dữ liệu Khách cục bộ của bạn vẫn được giữ nguyên.',
                                    style: TextStyle(
                                      fontSize: 14,
                                      height: 1.45,
                                      color: ExmaColors.mutedInk,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FilledButton(
                            key: const Key('guest-go-login'),
                            onPressed: () => context.go('/login'),
                            child: const Text('Đăng nhập / Đăng ký'),
                          ),
                          const SizedBox(height: 10),
                          ExmaSecondaryPillButton(
                            key: const Key('guest-continue-trial'),
                            onPressed: () => context.go('/guest-home'),
                            child: const Text('Tiếp tục dùng thử'),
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
