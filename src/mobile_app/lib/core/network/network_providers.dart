import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/env.dart';
import '../session/session_state.dart';
import '../storage/storage_providers.dart';
import 'api_client.dart';
import 'dio_api_client.dart';

final appConfigProvider =
    Provider<AppConfig>((ref) => AppConfig.forCurrentPlatform());

final dioProvider = Provider<Dio>((ref) {
  final config = ref.watch(appConfigProvider);
  return Dio(
    BaseOptions(
      baseUrl: config.baseUrl,
      connectTimeout: config.connectTimeout,
      receiveTimeout: config.receiveTimeout,
      sendTimeout: config.sendTimeout,
      contentType: Headers.jsonContentType,
    ),
  );
});

final apiClientProvider = Provider<ApiClient>((ref) {
  final dio = ref.watch(dioProvider);
  final tokenStore = ref.watch(tokenStoreProvider);
  final config = ref.watch(appConfigProvider);
  return DioApiClient(
    dio: dio,
    tokenStore: tokenStore,
    config: config,
    onConnected: () {
      if (ref.read(sessionProvider).isNetworkOffline) {
        ref.read(sessionProvider.notifier).setNetworkOffline(false);
      }
    },
    onUnauthorized: () async {
      final epoch = ref.read(tokenStoreProvider).sessionEpoch;
      final prevUserId = ref.read(sessionProvider).userId;
      final expired = await ref
          .read(sessionProvider.notifier)
          .expireSession(expectedEpoch: epoch);
      if (expired &&
          prevUserId != null &&
          prevUserId.isNotEmpty &&
          ref.read(sessionProvider).userId != prevUserId) {
        try {
          await ref.read(accountReadCacheProvider).clearForUser(prevUserId);
        } catch (_) {
          // Non-fatal if SQLite cache is unavailable in tests.
        }
      }
    },
  );
});
