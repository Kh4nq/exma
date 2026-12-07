import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../features/bills/application/bill_providers.dart';
import '../features/notifications/application/notification_controller.dart';
import 'theme.dart';

/// Floating frosted-sage 4-tab navigation shell + pastel `+` action button for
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

class _MainShellState extends ConsumerState<MainShell> {
  String? _bootstrappedScope;

  @override
  void initState() {
    super.initState();
    _scheduleBootstrapIfNeeded(ref.read(billSessionProvider));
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
            padding: EdgeInsets.only(bottom: 84 + bottomInset),
            child: widget.child,
          ),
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
                            height: 62,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE3EBC6)
                                  .withValues(alpha: 0.94),
                              borderRadius: BorderRadius.circular(32),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.92),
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
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _ShellTab(
                                  key: const Key('nav-home'),
                                  icon: Icons.home_outlined,
                                  activeIcon: Icons.home_rounded,
                                  tooltip: 'Trang chủ',
                                  selected: selected == 0,
                                  onTap: () => context.go('/home'),
                                ),
                                _ShellTab(
                                  key: const Key('nav-bills'),
                                  icon: Icons.receipt_long_outlined,
                                  activeIcon: Icons.receipt_long_rounded,
                                  tooltip: 'Hóa đơn',
                                  selected: selected == 1,
                                  onTap: () => context.go('/bills'),
                                ),
                                _ShellTab(
                                  key: const Key('nav-notifications'),
                                  icon: Icons.notifications_outlined,
                                  activeIcon: Icons.notifications_rounded,
                                  tooltip: 'Thông báo',
                                  selected: selected == 2,
                                  badgeCount: unreadCount,
                                  onTap: () => context.go('/notifications'),
                                ),
                                _ShellTab(
                                  key: const Key('nav-profile'),
                                  icon: Icons.person_outline_rounded,
                                  activeIcon: Icons.person_rounded,
                                  tooltip: 'Cá nhân',
                                  selected: selected == 3,
                                  onTap: () => context.go('/profile'),
                                ),
                              ],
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
                            backgroundColor: const Color(0xFFE5F0AE),
                            foregroundColor: ExmaColors.olive,
                            shape: CircleBorder(
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.92),
                                width: 1.5,
                              ),
                            ),
                            tooltip: 'Tạo hóa đơn',
                            onPressed: () => context.push('/bills/new'),
                            child: const Icon(Icons.add_rounded, size: 28),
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

class _ShellTab extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String tooltip;
  final bool selected;
  final int badgeCount;
  final VoidCallback onTap;

  const _ShellTab({
    super.key,
    required this.icon,
    required this.activeIcon,
    required this.tooltip,
    required this.selected,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final baseIcon = Icon(
      selected ? activeIcon : icon,
      size: 22,
      color: selected ? ExmaColors.olive : ExmaColors.mutedInk,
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
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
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
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  color: selected ? ExmaColors.olive : Colors.transparent,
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
