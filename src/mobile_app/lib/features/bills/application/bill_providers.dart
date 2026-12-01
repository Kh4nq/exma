import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/session/session_state.dart';
import '../../../core/network/network_providers.dart';
import '../../../core/storage/storage_providers.dart';
import '../../groups/application/group_providers.dart';
import '../../guest/data/guest_bill_repository.dart';
import '../data/remote_bill_repository.dart';
import '../domain/bill_repository.dart';
import '../../smart_ai/domain/suggestions.dart';
export '../../../core/session/session_state.dart' show AppMode, SessionState;

class BillParticipant {
  final String id, name;
  const BillParticipant(this.id, this.name);
}

class BillGroup {
  final String id, name;
  final List<BillParticipant> members;
  const BillGroup(this.id, this.name, this.members);
}

class AddedParticipantsNotifier extends StateNotifier<List<BillParticipant>> {
  AddedParticipantsNotifier(Ref ref) : super(const []) {
    ref.listen<SessionState>(billSessionProvider, (prev, next) {
      if (prev?.mode != next.mode ||
          prev?.scopeNamespace != next.scopeNamespace) {
        state = const [];
      }
    });
  }

  void upsert(BillParticipant participant) {
    final map = {for (final p in state) p.id: p};
    map[participant.id] = participant;
    state = map.values.toList();
  }

  void upsertAll(Iterable<BillParticipant> participants) {
    final map = {for (final p in state) p.id: p};
    for (final p in participants) {
      map[p.id] = p;
    }
    state = map.values.toList();
  }

  void clear() {
    state = const [];
  }
}

final remoteBillRepositoryProvider = Provider<RemoteBillRepository>((ref) {
  final session = ref.watch(billSessionProvider);
  return RemoteBillRepository(
    ref.watch(apiClientProvider),
    cacheStore: ref.watch(accountReadCacheProvider),
    userId: session.userId,
  );
});

final guestBillRepositoryProvider = Provider<GuestBillRepository>(
    (ref) => GuestBillRepository(ref.watch(exmaLocalDbProvider)));

final billRepositoryProvider = Provider<BillRepository>((ref) {
  final demo = ref.watch(demoModeProvider);
  final session = ref.watch(billSessionProvider);
  if (!demo && session.mode == AppMode.authenticated) {
    return ref.watch(remoteBillRepositoryProvider);
  }
  if (!demo && session.mode == AppMode.guestOffline) {
    return ref.watch(guestBillRepositoryProvider);
  }
  throw StateError(
      'Inject account or guest BillRepository for demo, guest or unauthenticated mode');
});

final billSessionProvider =
    Provider<SessionState>((ref) => ref.watch(sessionProvider));

final addedParticipantsProvider =
    StateNotifierProvider<AddedParticipantsNotifier, List<BillParticipant>>(
  (ref) => AddedParticipantsNotifier(ref),
);

final billParticipantsProvider = Provider<List<BillParticipant>>(
  (ref) => ref.watch(addedParticipantsProvider),
);

final billGroupsProvider = Provider<List<BillGroup>>((ref) {
  final session = ref.watch(billSessionProvider);
  final demo = ref.watch(demoModeProvider);
  if (!demo && session.mode != AppMode.authenticated) {
    return const [];
  }
  final groups = ref.watch(groupsListProvider).valueOrNull?.data;
  if (groups == null || groups.isEmpty) return const [];
  return [
    for (final g in groups)
      BillGroup(
        g.id,
        g.name,
        [
          for (final m in g.members) BillParticipant(m.userId, m.displayName),
        ],
      ),
  ];
});

final categoryClassifierProvider =
    Provider<CategoryClassifier>((ref) => StubCategoryClassifier());

final beneficiarySuggesterProvider =
    Provider<BeneficiarySuggester>((ref) => StubBeneficiarySuggester());

final billFilterProvider =
    StateProvider<BillFilter>((ref) => const BillFilter(limit: 100));

final billListProvider =
    FutureProvider<DataEnvelope<List<BillSummaryDto>>>((ref) async {
  final session = ref.watch(billSessionProvider);
  final demo = ref.watch(demoModeProvider);
  if (!demo && session.mode == AppMode.unauthenticated) {
    return DataEnvelope(
      data: const <BillSummaryDto>[],
      fetchedAt: DateTime.now().toUtc(),
    );
  }
  final filter = ref.watch(billFilterProvider);
  return ref.watch(billRepositoryProvider).listBills(filter);
});

final billTrashListProvider = FutureProvider.autoDispose<
    DataEnvelope<List<BillSummaryDto>>>((ref) async {
  final session = ref.watch(billSessionProvider);
  final demo = ref.watch(demoModeProvider);
  if (!demo && session.mode == AppMode.unauthenticated) {
    return DataEnvelope(
      data: const <BillSummaryDto>[],
      fetchedAt: DateTime.now().toUtc(),
    );
  }
  return ref
      .watch(billRepositoryProvider)
      .listBills(const BillFilter(view: 'TRASH', limit: 100));
});

final billDetailProvider = FutureProvider.autoDispose
    .family<DataEnvelope<BillDetail>, String>((ref, id) async {
  final session = ref.watch(billSessionProvider);
  final demo = ref.watch(demoModeProvider);
  if (!demo && session.mode == AppMode.unauthenticated) {
    throw const ApiError(
      statusCode: 401,
      code: 'UNAUTHORIZED',
      message: 'Phiên đăng nhập đã kết thúc.',
    );
  }
  return ref.watch(billRepositoryProvider).getBillDetail(id);
});

final demoModeProvider = Provider<bool>((ref) => false);
