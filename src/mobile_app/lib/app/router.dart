import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'main_shell.dart';
import '../features/auth/presentation/guest_require_login_screen.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/profile_screen.dart';
import '../features/auth/presentation/register_screen.dart';
import '../features/auth/presentation/verify_otp_screen.dart';
import '../features/bills/application/bill_providers.dart';
import '../features/bills/presentation/bill_cancel_screen.dart';
import '../features/bills/presentation/bill_detail_screen.dart';
import '../features/bills/presentation/bill_editor_screen.dart';
import '../features/bills/presentation/bill_trash_screen.dart';
import '../features/bills/presentation/bill_vault_screen.dart';
import '../features/groups/presentation/bill_claims_screen.dart';
import '../features/groups/presentation/claim_submission_screen.dart';
import '../features/groups/presentation/group_create_screen.dart';
import '../features/groups/presentation/group_detail_screen.dart';
import '../features/groups/presentation/groups_list_screen.dart';
import '../features/guest/presentation/guest_debts_screen.dart';
import '../features/guest/presentation/guest_pair_debt_screen.dart';
import '../features/home/presentation/guest_home_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/notifications/presentation/notifications_screen.dart';
import '../features/ocr/presentation/ocr_scan_screen.dart';
import '../features/smart_ai/corrections/correction_memory.dart';
import '../features/search_stats/presentation/item_search_screen.dart';
import '../features/search_stats/presentation/monthly_stats_screen.dart';
import '../features/search_stats/presentation/price_history_screen.dart';
import '../features/settlement/presentation/debts_screen.dart';
import '../features/settlement/presentation/payment_profile_screen.dart';
import '../features/settlement/presentation/settlement_create_screen.dart';
import '../features/settlement/presentation/settlement_detail_screen.dart';
import '../features/settlement/presentation/transfer_detail_screen.dart';
import '../features/settlement/presentation/transfer_qr_screen.dart';

const _authRoutes = {'/login', '/register', '/verify-otp'};
const _guestAllowedRoutes = {
  '/guest-home',
  '/guest-require-login',
  '/bills',
  '/bills/quick',
  '/bills/new',
  '/bills/trash',
  '/debts',
  '/search',
  '/search/history',
  '/stats',
};

/// Pure route guard matching HD02 §1 & §6:
/// - `guestOffline` redirects `/home` to `/guest-home`, allows `/bills/:id/cancel`,
///   `/debts`, and `/debts/pair/:userId` (`DP14`), and redirects account-only
///   routes to `/guest-require-login`.
/// - `unauthenticated` is redirected to `/login` for protected routes.
String? guardRoute(SessionState session, String location) {
  if (_authRoutes.contains(location)) {
    if (session.isAuthenticated) return '/home';
    return null;
  }

  final isGuestBillRoute =
      location.startsWith('/bills/') && !location.endsWith('/claims');
  final isGuestDebtPairRoute = location.startsWith('/debts/pair/');
  final isGuestAllowed = _guestAllowedRoutes.contains(location) ||
      isGuestBillRoute ||
      isGuestDebtPairRoute;

  if (session.isGuest) {
    if (location == '/home') return '/guest-home';
    return isGuestAllowed ? null : '/guest-require-login';
  }

  if (session.mode == AppMode.unauthenticated) {
    return location == '/guest-home' ? null : '/login';
  }

  return null;
}

class _RouterRefreshNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

final billRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();
  ref.listen<SessionState>(
    billSessionProvider,
    (_, __) => refreshNotifier.notify(),
  );
  final router = createBillRouter(
    initialLocation: '/home',
    refreshListenable: refreshNotifier,
    readSession: () => ref.read(billSessionProvider),
  );
  ref.onDispose(() {
    router.dispose();
    refreshNotifier.dispose();
  });
  return router;
});

GoRouter createBillRouter({
  String initialLocation = '/bills',
  SessionState? session,
  SessionState Function()? readSession,
  Listenable? refreshListenable,
}) {
  final sessionReader =
      readSession ?? (session != null ? () => session : null);
  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: refreshListenable,
    redirect: sessionReader == null
        ? null
        : (_, state) => guardRoute(sessionReader(), state.matchedLocation),
    routes: [
        GoRoute(
          path: '/login',
          builder: (_, __) => const LoginScreen(),
        ),
        GoRoute(
          path: '/register',
          builder: (_, __) => const RegisterScreen(),
        ),
        GoRoute(
          path: '/verify-otp',
          builder: (_, __) => const VerifyOtpScreen(),
        ),
        GoRoute(
          path: '/guest-home',
          builder: (_, __) => const GuestHomeScreen(),
        ),
        GoRoute(
          path: '/guest-require-login',
          builder: (_, __) => const GuestRequireLoginScreen(),
        ),
        ShellRoute(
          builder: (_, state, child) => MainShell(
            currentLocation: state.matchedLocation,
            child: child,
          ),
          routes: [
            GoRoute(path: '/home', builder: (_, s) => const HomeScreen()),
            GoRoute(path: '/bills', builder: (_, s) => const BillVaultScreen()),
            GoRoute(
              path: '/bills/trash',
              builder: (_, s) => const BillTrashScreen(),
            ),
            GoRoute(
              path: '/debts',
              builder: (_, s) => _DebtsRouteGate(
                initialScope: s.uri.queryParameters['scope'],
                initialGroupId: s.uri.queryParameters['groupId'],
              ),
            ),
            GoRoute(
              path: '/profile',
              builder: (_, __) => const ProfileScreen(),
            ),
          ],
        ),
        GoRoute(
          path: '/notifications',
          builder: (_, __) => const NotificationsScreen(),
        ),
        GoRoute(
          path: '/bills/quick',
          builder: (_, s) => _QuickSplitPlaceholderScreen(
            initialScope: s.uri.queryParameters['scope'],
          ),
        ),
        GoRoute(
          path: '/bills/new',
          builder: (_, s) => BillEditorScreen(
            initialScope: s.uri.queryParameters['scope'],
            initialGroupId: s.uri.queryParameters['groupId'],
            initialParticipantId: s.uri.queryParameters['participantId'],
            initialParticipantName: s.uri.queryParameters['participantName'],
            autoStartOcr: s.uri.queryParameters['ocr'] == '1',
          ),
        ),
        GoRoute(
          path: '/bills/:id/ocr',
          builder: (_, s) {
            final extra = s.extra;
            if (extra is ({CorrectionScope? memoryScope, bool allowBatch})) {
              return OcrScanScreen(
                memoryScope: extra.memoryScope,
                allowBatch: s.pathParameters['id'] == 'new' && extra.allowBatch,
              );
            }
            return OcrScanScreen(
              memoryScope: extra is CorrectionScope ? extra : null,
            );
          },
        ),
        GoRoute(
          path: '/bills/:id/edit',
          builder: (_, s) =>
              BillEditorScreen(draftId: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/bills/:id/claims',
          builder: (_, s) =>
              BillClaimsScreen(billId: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/bills/:id/cancel',
          builder: (_, s) =>
              BillCancelScreen(billId: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/bills/:id',
          builder: (_, s) => BillDetailScreen(billId: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/groups',
          builder: (_, __) => const GroupsListScreen(),
        ),
        GoRoute(
          path: '/groups/new',
          builder: (_, __) => const GroupCreateScreen(),
        ),
        GoRoute(
          path: '/groups/:id',
          builder: (_, s) =>
              GroupDetailScreen(groupId: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/claims/:requestId',
          builder: (_, s) => ClaimSubmissionScreen(
            claimRequestId: s.pathParameters['requestId']!,
          ),
        ),
        GoRoute(
          path: '/debts/pair/:userId',
          builder: (_, s) => _PairDebtRouteGate(
            counterpartyId: s.pathParameters['userId'] ?? '',
            counterpartyName: s.uri.queryParameters['name'],
          ),
        ),
        GoRoute(
          path: '/settlements/new',
          builder: (_, s) => SettlementCreateScreen(
            initialScope: s.uri.queryParameters['scope'],
            initialGroupId: s.uri.queryParameters['groupId'],
            initialCounterpartyId: s.uri.queryParameters['counterpartyId'],
          ),
        ),
        GoRoute(
          path: '/settlements/:id',
          builder: (_, s) =>
              SettlementDetailScreen(batchId: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/payment-profile',
          builder: (_, __) => const PaymentProfileScreen(),
        ),
        GoRoute(
          path: '/transfers/:id',
          builder: (_, s) =>
              TransferDetailScreen(transferId: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/transfers/:id/qr',
          builder: (_, s) =>
              TransferQrScreen(transferId: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/search',
          builder: (_, __) => const ItemSearchScreen(),
        ),
        GoRoute(
          path: '/search/history',
          builder: (_, s) => PriceHistoryScreen(
            normalizedName: s.uri.queryParameters['name'] ?? '',
            initialDisplayName: s.uri.queryParameters['display'],
            initialUnit: s.uri.queryParameters['unit'],
          ),
        ),
        GoRoute(
          path: '/stats',
          builder: (_, s) => MonthlyStatsScreen(
            initialMonth: s.uri.queryParameters['month'],
          ),
        ),
      ],
  );
}

/// Temporary placeholder for `/bills/quick` until `FE14` merges `QuickSplitScreen`.
class _QuickSplitPlaceholderScreen extends StatelessWidget {
  final String? initialScope;

  const _QuickSplitPlaceholderScreen({this.initialScope});

  @override
  Widget build(BuildContext context) {
    final trimmedScope = initialScope?.trim();
    final targetPath = (trimmedScope != null && trimmedScope.isNotEmpty)
        ? Uri(path: '/bills/new', queryParameters: {'scope': trimmedScope})
            .toString()
        : '/bills/new';
    return Scaffold(
      appBar: AppBar(title: const Text('Ghi nợ nhanh')),
      body: SafeArea(
        child: Padding(
          key: const Key('quick-split-placeholder'),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Màn Ghi nợ nhanh đang được hoàn thiện ở gói giao diện tiếp theo.',
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => context.pushReplacement(targetPath),
                child: const Text('Mở nhập hóa đơn chi tiết'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Temporary placeholder for `/debts/pair/:userId` until `DP-Q1` merges `PairDebtScreen`.
class _PairDebtPlaceholderScreen extends StatelessWidget {
  final String counterpartyId;
  final String? counterpartyName;

  const _PairDebtPlaceholderScreen({
    required this.counterpartyId,
    this.counterpartyName,
  });

  @override
  Widget build(BuildContext context) {
    final display = (counterpartyName != null &&
            counterpartyName!.trim().isNotEmpty)
        ? counterpartyName!.trim()
        : counterpartyId;
    return Scaffold(
      appBar: AppBar(title: const Text('Sổ nợ 1-1')),
      body: SafeArea(
        child: Padding(
          key: const Key('pair-debt-placeholder'),
          padding: const EdgeInsets.all(20),
          child: Text(
            'Chi tiết công nợ 1-1 với $display sẽ hiển thị đầy đủ sau khi tích hợp màn Sổ nợ.',
          ),
        ),
      ),
    );
  }
}

class _DebtsRouteGate extends ConsumerWidget {
  final String? initialScope;
  final String? initialGroupId;

  const _DebtsRouteGate({this.initialScope, this.initialGroupId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(billSessionProvider).isGuest) {
      return const GuestDebtsScreen();
    }
    return DebtsScreen(
      initialScope: initialScope,
      initialGroupId: initialGroupId,
    );
  }
}

class _PairDebtRouteGate extends ConsumerWidget {
  final String counterpartyId;
  final String? counterpartyName;

  const _PairDebtRouteGate({
    required this.counterpartyId,
    this.counterpartyName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(billSessionProvider).isGuest) {
      return GuestPairDebtScreen(
        counterpartyId: counterpartyId,
        counterpartyName: counterpartyName,
      );
    }
    return _PairDebtPlaceholderScreen(
      counterpartyId: counterpartyId,
      counterpartyName: counterpartyName,
    );
  }
}
