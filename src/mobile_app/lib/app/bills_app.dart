import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../features/auth/application/auth_controller.dart';
import '../features/bills/application/bill_providers.dart';
import '../features/notifications/application/notification_controller.dart';
import '../features/notifications/application/push_routing_coordinator.dart';
import 'router.dart';
import 'theme.dart';

/// Root ExMa application widget that restores any persisted JWT session once
/// on startup (unless running in opt-in demo mock mode) and mounts [BillsApp].
class ExmaApp extends ConsumerStatefulWidget {
  const ExmaApp({super.key});

  @override
  ConsumerState<ExmaApp> createState() => _ExmaAppState();
}

class _ExmaAppState extends ConsumerState<ExmaApp> {
  bool _bootstrapped = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _restoreOnce();
    });
  }

  Future<void> _restoreOnce() async {
    if (_bootstrapped || !mounted) return;
    _bootstrapped = true;
    if (ref.read(demoModeProvider)) return;
    await ref.read(authControllerProvider.notifier).restoreSession();
  }

  @override
  Widget build(BuildContext context) => const BillsApp();
}

class BillsApp extends ConsumerStatefulWidget {
  const BillsApp({super.key});

  @override
  ConsumerState<BillsApp> createState() => _BillsAppState();
}

class _BillsAppState extends ConsumerState<BillsApp>
    with WidgetsBindingObserver {
  final _scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();
  late final PushRoutingCoordinator _pushCoordinator;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pushCoordinator = PushRoutingCoordinator(
      ref: ref,
      scaffoldMessengerKey: _scaffoldMessengerKey,
    );
    Future.microtask(_pushCoordinator.start);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pushCoordinator.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        ref.read(billSessionProvider).isAuthenticated) {
      ref.read(notificationControllerProvider.notifier).refreshRelatedData();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<SessionState>(
      billSessionProvider,
      _pushCoordinator.onSessionChanged,
    );
    return MaterialApp.router(
      title: 'ExMa',
      debugShowCheckedModeBanner: false,
      theme: exmaTheme(),
      scaffoldMessengerKey: _scaffoldMessengerKey,
      routerConfig: ref.watch(billRouterProvider),
    );
  }
}
