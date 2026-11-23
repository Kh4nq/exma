import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../features/bills/presentation/bill_vault_screen.dart';
import '../features/ocr/presentation/ocr_scan_screen.dart';
import '../features/bills/presentation/bill_editor_screen.dart';
import '../features/bills/presentation/bill_detail_screen.dart';

final billRouterProvider = Provider<GoRouter>((ref) {
  final router = createBillRouter();
  ref.onDispose(router.dispose);
  return router;
});
GoRouter createBillRouter({String initialLocation = '/bills'}) =>
    GoRouter(initialLocation: initialLocation, routes: [
      GoRoute(path: '/home', redirect: (_, s) => '/bills'),
      GoRoute(path: '/bills', builder: (_, s) => const BillVaultScreen()),
      GoRoute(path: '/bills/new', builder: (_, s) => const BillEditorScreen()),
      GoRoute(
          path: '/bills/trash',
          builder: (context, s) => Scaffold(
              appBar: AppBar(title: const Text('Thùng rác')),
              body: const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Thùng rác sẽ được tích hợp trong FE8.')))),
      GoRoute(path: '/bills/:id/ocr', builder: (_, s) => const OcrScanScreen()),
      GoRoute(
          path: '/bills/:id/edit',
          builder: (_, s) =>
              BillEditorScreen(draftId: s.pathParameters['id']!)),
      GoRoute(
          path: '/bills/:id',
          builder: (_, s) => BillDetailScreen(billId: s.pathParameters['id']!)),
    ]);
