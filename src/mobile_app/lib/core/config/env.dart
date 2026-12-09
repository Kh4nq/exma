import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

/// Environment configuration for the ExMa mobile application.
enum AppEnvironment { devEmulator, devLan, staging, production }

/// Compile-time `--dart-define` flags for ExMa startup behavior.
abstract final class ExmaEnv {
  static const bool demoMockMode = bool.fromEnvironment(
    'EXMA_DEMO_MOCK',
    defaultValue: false,
  );
}

/// Runtime API and platform configuration (never hardcodes production secrets).
class AppConfig {
  static const bool _hasDefinedBaseUrl =
      bool.hasEnvironment('EXMA_API_BASE_URL');
  static const String _definedBaseUrl =
      String.fromEnvironment('EXMA_API_BASE_URL');

  final AppEnvironment environment;
  final String baseUrl;
  final Duration connectTimeout;
  final Duration receiveTimeout;
  final Duration sendTimeout;
  final String clientPlatform;

  const AppConfig({
    this.environment = AppEnvironment.devEmulator,
    this.baseUrl = const String.fromEnvironment(
      'EXMA_API_BASE_URL',
      defaultValue: 'http://10.0.2.2:8000/api/v1',
    ),
    this.connectTimeout = const Duration(seconds: 10),
    this.receiveTimeout = const Duration(seconds: 15),
    this.sendTimeout = const Duration(seconds: 15),
    this.clientPlatform = 'android-flutter',
  });

  /// Resolves platform-appropriate `baseUrl` and `X-Client-Platform` when
  /// `--dart-define=EXMA_API_BASE_URL` is not explicitly provided.
  factory AppConfig.forCurrentPlatform({
    TargetPlatform? platform,
    bool? isWeb,
  }) {
    final web = isWeb ?? kIsWeb;
    final target = platform ?? defaultTargetPlatform;

    final resolvedBaseUrl =
        (_hasDefinedBaseUrl && _definedBaseUrl.trim().isNotEmpty)
            ? _definedBaseUrl.trim()
            : (!web && target == TargetPlatform.android)
                ? 'http://10.0.2.2:8000/api/v1'
                : 'http://localhost:8000/api/v1';

    final resolvedPlatform = web
        ? 'web-flutter'
        : switch (target) {
            TargetPlatform.android => 'android-flutter',
            TargetPlatform.iOS => 'ios-flutter',
            _ => 'desktop-flutter',
          };

    return AppConfig(
      baseUrl: resolvedBaseUrl,
      clientPlatform: resolvedPlatform,
    );
  }
}
