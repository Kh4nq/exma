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
}
