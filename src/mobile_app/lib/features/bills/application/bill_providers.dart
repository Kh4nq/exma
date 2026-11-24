import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/bill_repository.dart';
import '../../smart_ai/domain/suggestions.dart';

enum AppMode { unauthenticated, guestOffline, authenticated }

class SessionState {
  final AppMode mode;
  final String? userId, displayName, email;
  final bool isNetworkOffline;
  const SessionState(
      {required this.mode,
      this.userId,
      this.displayName,
      this.email,
      this.isNetworkOffline = false});
  String get scopeNamespace =>
      mode == AppMode.authenticated ? 'user:$userId' : 'guest:local';
}

class BillParticipant {
  final String id, name;
  const BillParticipant(this.id, this.name);
}

class BillGroup {
  final String id, name;
  final List<BillParticipant> members;
  const BillGroup(this.id, this.name, this.members);
}

final billRepositoryProvider = Provider<BillRepository>(
    (ref) => throw StateError('Inject account or guest BillRepository'));
final billSessionProvider = Provider<SessionState>(
    (ref) => const SessionState(mode: AppMode.unauthenticated));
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
final billDetailProvider = FutureProvider.autoDispose
    .family<DataEnvelope<BillDetail>, String>(
        (ref, id) => ref.watch(billRepositoryProvider).getBillDetail(id));
final demoModeProvider = Provider<bool>((ref) => false);
