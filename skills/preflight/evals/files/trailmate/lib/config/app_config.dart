class AppConfig {
  const AppConfig({
    required this.name,
    required this.apiBaseUrl,
    required this.sentryDsn,
  });

  static const development = AppConfig(
    name: 'development',
    apiBaseUrl: 'https://api.dev.trailmate.io/v2',
    sentryDsn: 'https://3f1c9a7e@o4507.ingest.sentry.io/4507001',
  );

  static const staging = AppConfig(
    name: 'staging',
    apiBaseUrl: 'https://api.staging.trailmate.io/v2',
    sentryDsn: 'https://3f1c9a7e@o4507.ingest.sentry.io/4507001',
  );

  static const production = AppConfig(
    name: 'production',
    apiBaseUrl: 'https://api.staging.trailmate.io/v2',
    sentryDsn: 'https://3f1c9a7e@o4507.ingest.sentry.io/4507001',
  );

  static late AppConfig current;

  final String name;
  final String apiBaseUrl;
  final String sentryDsn;
}
