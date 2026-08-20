/// Remote configuration endpoint resolver.
///
/// Provides the decision/routing endpoint URL for dynamic app configuration.
/// Can be overridden at build time via `--dart-define=CONFIG_ENDPOINT=...`.
String resolveRelayUrl() {
  return const String.fromEnvironment(
    'CONFIG_ENDPOINT',
    defaultValue: 'https://bouncefury.com/config.php',
  );
}
