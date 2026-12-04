import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../features/bills/application/bill_providers.dart';
import '../features/notifications/application/notification_controller.dart';

/// Floating pill 4-tab navigation shell + `+` FAB for authenticated sessions
/// (Figma node-id=102-5942). Guest mode renders [child] without account tabs.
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
      body: Stack(
        children: [
          Padding(
            padding: EdgeInsets.only(bottom: 84 + bottomInset),
            child: widget.child,
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: Material(
                      color: Colors.white,
                      elevation: 4,
                      shadowColor: const Color(0x1F000000),
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(32),
                        side: const BorderSide(color: Color(0xFFE2E5D8)),
                      ),
                      child: SizedBox(
                        height: 60,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _ShellTab(
                                key: const Key('nav-home'),
                                icon: Icons.home_outlined,
                                activeIcon: Icons.home,
                                tooltip: 'Trang chủ',
                                selected: selected == 0,
                                onTap: () => context.go('/home'),
                              ),
                              _ShellTab(
                                key: const Key('nav-bills'),
                                icon: Icons.receipt_long_outlined,
                                activeIcon: Icons.receipt_long,
                                tooltip: 'Hóa đơn',
                                selected: selected == 1,
                                onTap: () => context.go('/bills'),
                              ),
                              _ShellTab(
                                key: const Key('nav-notifications'),
                                icon: Icons.notifications_outlined,
                                activeIcon: Icons.notifications,
                                tooltip: 'Thông báo',
                                selected: selected == 2,
                                badgeCount: unreadCount,
                                onTap: () => context.go('/notifications'),
                              ),
                              _ShellTab(
                                key: const Key('nav-profile'),
                                icon: Icons.person_outline,
                                activeIcon: Icons.person,
                                tooltip: 'Cá nhân',
                                selected: selected == 3,
                                onTap: () => context.go('/profile'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  FloatingActionButton(
                    key: const Key('nav-add-bill'),
                    heroTag: 'main-shell-add-bill',
                    backgroundColor: const Color(0xFF4A582C),
                    foregroundColor: Colors.white,
                    shape: const CircleBorder(),
                    tooltip: 'Tạo hóa đơn',
                    onPressed: () => context.push('/bills/new'),
                    child: const Icon(Icons.add),
                  ),
                ],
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
    const olive = Color(0xFF4A582C);
    const pastel = Color(0xFFECF2C4);

    final iconWidget = Icon(
      selected ? activeIcon : icon,
      color: selected ? olive : const Color(0xFF5D6351),
    );

    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? pastel : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: badgeCount > 0
              ? Badge(
                  label: Text(badgeCount > 9 ? '9+' : '$badgeCount'),
                  child: iconWidget,
                )
              : iconWidget,
        ),
      ),
    );
  }
}
