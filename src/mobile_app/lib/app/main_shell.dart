import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../features/bills/application/bill_providers.dart';
import '../features/notifications/application/notification_controller.dart';
import 'theme.dart';

/// Floating frosted-sage 4-tab navigation shell + `+` quick-add popover for
/// authenticated sessions (Figma `node-id=102-5942`, `UI-04` & `UI-40`).
/// Guest mode renders [child] without account tabs.
class MainShell extends ConsumerStatefulWidget {
  final String currentLocation;
  final Widget child;

  const MainShell({
    super.key,
    required this.currentLocation,
    required this.child,
  });

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell>
    with WidgetsBindingObserver {
  String? _bootstrappedScope;
  bool _isAddMenuOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleBootstrapIfNeeded(ref.read(billSessionProvider));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        ref.read(billSessionProvider).isAuthenticated) {
      ref.read(notificationControllerProvider.notifier).refreshUnreadSilently();
    }
  }

  @override
  void didUpdateWidget(covariant MainShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentLocation != widget.currentLocation && _isAddMenuOpen) {
      _isAddMenuOpen = false;
    }
  }

  void _scheduleBootstrapIfNeeded(SessionState session) {
    if (!session.isAuthenticated) {
      _bootstrappedScope = null;
      return;
    }
    if (_bootstrappedScope == session.scopeNamespace) return;
    _bootstrappedScope = session.scopeNamespace;
    Future.microtask(() {
      if (!mounted) return;
      ref
          .read(notificationControllerProvider.notifier)
          .bootstrapAuthenticatedSession();
    });
  }

  int _selectedIndex() {
    if (widget.currentLocation.startsWith('/bills')) return 1;
    if (widget.currentLocation.startsWith('/notifications')) return 2;
    if (widget.currentLocation.startsWith('/profile')) return 3;
    return 0;
  }

  void _goTab(String route) {
    if (_isAddMenuOpen) {
      setState(() => _isAddMenuOpen = false);
    }
    context.go(route);
    if (ref.read(billSessionProvider).isAuthenticated) {
      ref.read(notificationControllerProvider.notifier).refreshUnreadSilently();
    }
  }

  void _openQuickAdd(String route) {
    setState(() => _isAddMenuOpen = false);
    context.push(route);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<SessionState>(
      billSessionProvider,
      (_, next) => _scheduleBootstrapIfNeeded(next),
    );
    final session = ref.watch(billSessionProvider);
    if (!session.isAuthenticated) return widget.child;

    final unreadCount = ref.watch(unreadNotificationCountProvider);
    final selected = _selectedIndex();
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: ExmaColors.cream,
      body: Stack(
        children: [
          Padding(
            padding: EdgeInsets.only(bottom: 86 + bottomInset),
            child: widget.child,
          ),
          if (_isAddMenuOpen) ...[
            Positioned.fill(
              child: GestureDetector(
                key: const Key('nav-add-bill-backdrop'),
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _isAddMenuOpen = false),
                child: ColoredBox(
                  color: ExmaColors.pastelInk.withValues(alpha: 0.06),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 84 + bottomInset,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                    child: Material(
                      key: const Key('nav-add-bill-menu'),
                      color: Colors.white.withValues(alpha: 0.98),
                      borderRadius: BorderRadius.circular(26),
                      elevation: 0,
                      clipBehavior: Clip.antiAlias,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(26),
                          border: Border.all(
                            color: ExmaColors.border,
                            width: 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: ExmaColors.olive.withValues(alpha: 0.12),
                              blurRadius: 24,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _QuickAddMenuItem(
                              itemKey: const Key('nav-add-bill-ocr'),
                              icon: Icons.camera_alt_outlined,
                              label: 'Thêm ảnh / Chụp ảnh',
                              onTap: () => _openQuickAdd('/bills/new?ocr=1'),
                            ),
                            const SizedBox(height: 4),
                            _QuickAddMenuItem(
                              itemKey: const Key('nav-add-bill-manual'),
                              icon: Icons.edit_outlined,
                              label: 'Nhập thủ công',
                              onTap: () => _openQuickAdd('/bills/new'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 64,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(32),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.94),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      ExmaColors.olive.withValues(alpha: 0.08),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(32),
                              child: BackdropFilter(
                                filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                                child: Container(
                                  color: const Color(0xFFE3EAC8)
                                      .withValues(alpha: 0.88),
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 6),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceEvenly,
                                    children: [
                                      _ShellTab(
                                        key: const Key('nav-home'),
                                        icon: Icons.home_outlined,
                                        tooltip: 'Trang chủ',
                                        selected: selected == 0,
                                        onTap: () => _goTab('/home'),
                                      ),
                                      _ShellTab(
                                        key: const Key('nav-bills'),
                                        icon: Icons.receipt_long_outlined,
                                        tooltip: 'Hóa đơn',
                                        selected: selected == 1,
                                        onTap: () => _goTab('/bills'),
                                      ),
                                      _ShellTab(
                                        key: const Key('nav-notifications'),
                                        icon: Icons.notifications_outlined,
                                        tooltip: 'Thông báo',
                                        selected: selected == 2,
                                        badgeCount: unreadCount,
                                        onTap: () => _goTab('/notifications'),
                                      ),
                                      _ShellTab(
                                        key: const Key('nav-profile'),
                                        icon: Icons.person_outline_rounded,
                                        tooltip: 'Cá nhân',
                                        selected: selected == 3,
                                        onTap: () => _goTab('/profile'),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: ExmaColors.olive.withValues(alpha: 0.12),
                                blurRadius: 14,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: FloatingActionButton(
                            key: const Key('nav-add-bill'),
                            heroTag: 'main-shell-add-bill',
                            elevation: 0,
                            highlightElevation: 0,
                            backgroundColor: _isAddMenuOpen
                                ? const Color(0xFFECEEE0)
                                : const Color(0xFFE7F0AE),
                            foregroundColor: ExmaColors.pastelInk,
                            shape: CircleBorder(
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.94),
                                width: 1.5,
                              ),
                            ),
                            tooltip: _isAddMenuOpen
                                ? 'Đóng menu tạo hóa đơn'
                                : 'Tạo hóa đơn',
                            onPressed: () => setState(
                              () => _isAddMenuOpen = !_isAddMenuOpen,
                            ),
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 160),
                              child: Icon(
                                _isAddMenuOpen
                                    ? Icons.close_rounded
                                    : Icons.add_rounded,
                                key: ValueKey(_isAddMenuOpen),
                                size: _isAddMenuOpen ? 25 : 28,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAddMenuItem extends StatelessWidget {
  final Key itemKey;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickAddMenuItem({
    required this.itemKey,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: itemKey,
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: ExmaColors.pastel,
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 21, color: ExmaColors.olive),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: ExmaColors.pastelInk,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShellTab extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool selected;
  final int badgeCount;
  final VoidCallback onTap;

  const _ShellTab({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.selected,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final baseIcon = Icon(
      icon,
      size: 22,
      color: selected ? ExmaColors.pastelInk : ExmaColors.oliveSoft,
    );

    final iconWithBadge = badgeCount > 0
        ? Badge(
            backgroundColor: ExmaColors.olive,
            textColor: Colors.white,
            label: Text(badgeCount > 9 ? '9+' : '$badgeCount'),
            child: baseIcon,
          )
        : baseIcon;

    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? ExmaColors.pastel : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              iconWithBadge,
              const SizedBox(height: 3),
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 4.5,
                height: 4.5,
                decoration: BoxDecoration(
                  color: selected ? ExmaColors.pastelInk : Colors.transparent,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
