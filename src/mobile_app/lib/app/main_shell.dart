import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../features/bills/application/bill_providers.dart';
import '../features/guest/application/guest_sync_providers.dart';
import '../features/guest/presentation/guest_sync_prompt_sheet.dart';
import '../features/notifications/application/notification_controller.dart';
import 'theme.dart';

/// Floating frosted-sage 4-tab navigation shell + `+` quick-add popover for
/// authenticated sessions (Sprint 4 `DP13`, `UI-04` & `UI-40`).
/// Guest mode renders [child] without account tabs.
///
/// The shared AppBar is intentionally omitted so child screens keep their own
/// headers cleanly; [MainShellNotificationBell] is exposed for `HomeScreen`.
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

/// Compact notification bell button (`>= 48x48dp`) with unread count badge,
/// placed beside the search bar on [HomeScreen] when the shared shell AppBar is hidden.
class MainShellNotificationBell extends ConsumerWidget {
  const MainShellNotificationBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unreadCount = ref.watch(unreadNotificationCountProvider);
    const baseIcon = Icon(
      Icons.notifications_outlined,
      size: 22,
      color: ExmaColors.pastelInk,
    );
    final iconWidget = unreadCount > 0
        ? Badge(
            backgroundColor: ExmaColors.olive,
            textColor: Colors.white,
            label: Text(unreadCount > 9 ? '9+' : '$unreadCount'),
            child: baseIcon,
          )
        : baseIcon;

    return Tooltip(
      message: 'Thông báo',
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(
          side: BorderSide(color: ExmaColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const Key('nav-notifications'),
          customBorder: const CircleBorder(),
          onTap: () => context.push('/notifications'),
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(child: iconWidget),
          ),
        ),
      ),
    );
  }
}

class _MainShellState extends ConsumerState<MainShell>
    with WidgetsBindingObserver {
  static const List<({Key key, IconData icon, String label, String route})>
      _tabs = [
    (
      key: Key('nav-home'),
      icon: Icons.home_outlined,
      label: 'Tổng quan',
      route: '/home',
    ),
    (
      key: Key('nav-bills'),
      icon: Icons.receipt_long_outlined,
      label: 'Hóa đơn',
      route: '/bills',
    ),
    (
      key: Key('nav-debts'),
      icon: Icons.account_balance_wallet_outlined,
      label: 'Sổ nợ',
      route: '/debts',
    ),
    (
      key: Key('nav-profile'),
      icon: Icons.person_outline_rounded,
      label: 'Cá nhân',
      route: '/profile',
    ),
  ];

  String? _bootstrappedScope;
  bool _isAddMenuOpen = false;
  bool _isGuestSyncSheetOpen = false;
  int _guestSyncSheetGen = 0;
  BuildContext? _guestSyncSheetContext;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleBootstrapIfNeeded(ref.read(billSessionProvider));
  }

  @override
  void dispose() {
    final sheetCtx = _guestSyncSheetContext;
    if (_isGuestSyncSheetOpen && sheetCtx != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (sheetCtx.mounted) {
          Navigator.of(sheetCtx).pop();
        }
      });
    }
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
      ref.read(guestSyncControllerProvider.notifier).checkForPostLoginPrompt();
    });
  }

  void _showGuestSyncPromptIfNeeded() {
    if (!mounted || _isGuestSyncSheetOpen) return;
    final syncState = ref.read(guestSyncControllerProvider);
    if (!syncState.promptVisible) return;
    final gen = ++_guestSyncSheetGen;
    final openedForUserId = syncState.plan?.targetUserId;
    _isGuestSyncSheetOpen = true;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: true,
      backgroundColor: ExmaColors.cream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        _guestSyncSheetContext = sheetCtx;
        return const GuestSyncPromptSheet();
      },
    ).whenComplete(() {
      if (gen == _guestSyncSheetGen) {
        _isGuestSyncSheetOpen = false;
        _guestSyncSheetContext = null;
      }
      if (!mounted) return;
      final current = ref.read(guestSyncControllerProvider);
      if (current.promptVisible &&
          current.plan?.targetUserId == openedForUserId) {
        ref.read(guestSyncControllerProvider.notifier).dismissPrompt();
      } else if (current.promptVisible) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showGuestSyncPromptIfNeeded();
        });
        WidgetsBinding.instance.ensureVisualUpdate();
      }
    });
  }

  void _closeGuestSyncSheetIfOpen() {
    final sheetCtx = _guestSyncSheetContext;
    if (!_isGuestSyncSheetOpen || sheetCtx == null) return;
    if (sheetCtx.mounted) {
      Navigator.of(sheetCtx).pop();
    }
  }

  int _selectedIndex() {
    if (widget.currentLocation.startsWith('/bills')) return 1;
    if (widget.currentLocation.startsWith('/debts')) return 2;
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
      (prev, next) {
        _scheduleBootstrapIfNeeded(next);
        if ((prev?.isNetworkOffline ?? false) &&
            !next.isNetworkOffline &&
            next.isAuthenticated) {
          ref
              .read(guestSyncControllerProvider.notifier)
              .checkForPostLoginPrompt();
        }
      },
    );
    ref.listen<GuestSyncUiState>(
      guestSyncControllerProvider,
      (prev, next) {
        if (next.promptVisible && !(prev?.promptVisible ?? false)) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _showGuestSyncPromptIfNeeded();
          });
          WidgetsBinding.instance.ensureVisualUpdate();
        } else if (!next.promptVisible && _isGuestSyncSheetOpen) {
          _closeGuestSyncSheetIfOpen();
        }
      },
    );
    final session = ref.watch(billSessionProvider);
    if (!session.isAuthenticated) return widget.child;

    final selected = _selectedIndex();
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return PopScope(
      canPop: !_isAddMenuOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isAddMenuOpen) {
          setState(() => _isAddMenuOpen = false);
        }
      },
      child: Scaffold(
        backgroundColor: ExmaColors.cream,
        body: Stack(
        children: [
          Padding(
            padding: EdgeInsets.only(bottom: 90 + bottomInset),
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
              bottom: 88 + bottomInset,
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
                              itemKey: const Key('nav-add-bill-quick'),
                              icon: Icons.bolt_rounded,
                              label: 'Ghi nợ nhanh',
                              onTap: () => _openQuickAdd('/bills/quick'),
                            ),
                            const SizedBox(height: 4),
                            _QuickAddMenuItem(
                              itemKey: const Key('nav-add-bill-ocr'),
                              icon: Icons.camera_alt_outlined,
                              label: 'Quét hóa đơn',
                              onTap: () => _openQuickAdd('/bills/new?ocr=1'),
                            ),
                            const SizedBox(height: 4),
                            _QuickAddMenuItem(
                              itemKey: const Key('nav-add-bill-manual'),
                              icon: Icons.edit_outlined,
                              label: 'Nhập chi tiết',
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
                            height: 68,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(34),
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
                              borderRadius: BorderRadius.circular(34),
                              child: BackdropFilter(
                                filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                                child: Container(
                                  color: const Color(0xFFE3EAC8)
                                      .withValues(alpha: 0.88),
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 4),
                                  child: Row(
                                    children: [
                                      for (var i = 0; i < _tabs.length; i++)
                                        Expanded(
                                          child: _ShellTab(
                                            key: _tabs[i].key,
                                            icon: _tabs[i].icon,
                                            label: _tabs[i].label,
                                            selected: selected == i,
                                            onTap: () => _goTab(_tabs[i].route),
                                          ),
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
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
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
      ),
    );
  }
}

class _ShellTab extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ShellTab({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fgColor = selected ? ExmaColors.pastelInk : ExmaColors.oliveSoft;
    return Tooltip(
      message: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
            decoration: BoxDecoration(
              color: selected ? ExmaColors.pastel : Colors.transparent,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 21, color: fgColor),
                const SizedBox(height: 2),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.1,
                        fontWeight:
                            selected ? FontWeight.w800 : FontWeight.w600,
                        color: fgColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
