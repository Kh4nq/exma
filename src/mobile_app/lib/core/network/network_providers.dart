import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/env.dart';
import '../session/session_state.dart';
import 'api_client.dart';
import 'dio_api_client.dart';

final appConfigProvider = Provider<AppConfig>((ref) => const AppConfig());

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
    onUnauthorized: () => ref.read(sessionProvider.notifier).logout(),
  );
});
