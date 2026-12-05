import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../features/auth/application/auth_controller.dart';
import '../features/bills/application/bill_providers.dart';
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

class BillsApp extends ConsumerWidget {
  const BillsApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
      title: 'ExMa',
      debugShowCheckedModeBanner: false,
      theme: exmaTheme(),
      routerConfig: ref.watch(billRouterProvider));
}
