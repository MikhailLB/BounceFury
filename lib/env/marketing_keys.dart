/// Marketing and analytics configuration keys.
///
/// Can be overridden at build time via `--dart-define=AF_DEV_KEY=...`
/// and `--dart-define=FCM_PROJECT_ID=...`.
library;

/// AppsFlyer dev key.
String resolveMarketingKey() {
  return const String.fromEnvironment(
    'AF_DEV_KEY',
    defaultValue: '5sxnFWSMXkc69WcmHMqfrG',
  );
}

/// Firebase Cloud Messaging sender id (project number).
String resolveMessagingProject() {
  return const String.fromEnvironment(
    'FCM_PROJECT_ID',
    defaultValue: '898615624125',
  );
}

/// Builds the GCD (Get Conversion Data) endpoint used to retrieve
/// attribution payload.
String buildGcdUrl({
  required String appBundle,
  required String deviceId,
}) {
  const base = 'https://gcdsdk.appsflyer.com/install_data/v4.0/';
  return '$base$appBundle?app_id=$appBundle&device_id=$deviceId';
}
