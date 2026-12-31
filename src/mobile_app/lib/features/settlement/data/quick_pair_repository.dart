import 'package:uuid/uuid.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import '../domain/settlement_models.dart';

class QuickPairRepository {
  QuickPairRepository(this._client);
  final ApiClient _client;
  final _until = <String, DateTime>{};
  final _sending = <String>{};

  Future<SettlementBatchDto> issue(
      {required String peer,
      required int amount,
      required int expectedAvailableNetVnd,
      required String note,
      required String key}) async {
    if (amount <= 0 ||
        amount > expectedAvailableNetVnd.abs() ||
        amount > 1000000000000 ||
        peer.trim().isEmpty ||
        note.trim().runes.length > 300) {
      throw ArgumentError('Invalid quick payment');
    }
    final result = await _client.post('/settlements/quick-pair',
        body: {
          'counterparty_id': peer,
          'expected_available_net_vnd': expectedAvailableNetVnd,
          // Bound even full payments to the amount explicitly reviewed.
          'amount_vnd': amount,
          if (note.trim().isNotEmpty) 'note': note.trim(),
        },
        idempotencyKey: key);
    return SettlementBatchDto.fromJson(result.data);
  }

  /// Null on success. The server enforces this per sender/target across devices.
  Future<Duration?> remind(String peer, {String? transferId}) async {
    final remaining = _until[peer]?.difference(DateTime.now());
    if (remaining != null && remaining > Duration.zero) return remaining;
    if (!_sending.add(peer)) return Duration.zero;
    try {
      final result = await _client.post('/debts/remind',
          body: {
            'target_user_id': peer,
            if (transferId != null) 'transfer_id': transferId,
          },
          idempotencyKey: const Uuid().v4());
      final until =
          DateTime.tryParse(result.data['cooldown_until'] as String? ?? '');
      _until[peer] = DateTime.now().add(
          until?.difference(result.serverTime) ?? const Duration(hours: 24));
      return null;
    } on ApiError catch (e) {
      if (e.statusCode != 429) rethrow;
      final seconds = int.tryParse('${e.details['retry_after_seconds']}');
      final delay =
          Duration(seconds: seconds != null && seconds > 0 ? seconds : 86400);
      _until[peer] = DateTime.now().add(delay);
      return delay;
    } finally {
      _sending.remove(peer);
    }
  }
}
