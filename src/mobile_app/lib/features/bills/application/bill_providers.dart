import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/session/session_state.dart';
import '../../../core/network/network_providers.dart';
import '../../../core/storage/storage_providers.dart';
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

final remoteBillRepositoryProvider = Provider<RemoteBillRepository>(
    (ref) => RemoteBillRepository(ref.watch(apiClientProvider)));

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
final billParticipantsProvider =
    Provider<List<BillParticipant>>((ref) => const []);
final billGroupsProvider = Provider<List<BillGroup>>((ref) => const []);
final categoryClassifierProvider =
    Provider<CategoryClassifier>((ref) => StubCategoryClassifier());
final beneficiarySuggesterProvider =
    Provider<BeneficiarySuggester>((ref) => StubBeneficiarySuggester());
final billFilterProvider =
    StateProvider<BillFilter>((ref) => const BillFilter(limit: 100));
final billListProvider = FutureProvider((ref) =>
    ref.watch(billRepositoryProvider).listBills(ref.watch(billFilterProvider)));
final billTrashListProvider = FutureProvider.autoDispose((ref) => ref
    .watch(billRepositoryProvider)
    .listBills(const BillFilter(view: 'TRASH', limit: 100)));
final billDetailProvider = FutureProvider.autoDispose
    .family<DataEnvelope<BillDetail>, String>(
        (ref, id) => ref.watch(billRepositoryProvider).getBillDetail(id));
final demoModeProvider = Provider<bool>((ref) => false);
