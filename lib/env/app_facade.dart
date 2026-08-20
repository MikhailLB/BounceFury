import 'external_pages.dart';
import 'marketing_keys.dart';
import 'relay_keys.dart';

/// Central facade for application-wide constants and configuration.
class AppFacade {
  static const String bundleId = 'com.furybounce.bouncefury';

  static const String storeBundleId = bundleId;

  static const String displayName = 'Bounce Fury';

  /// Token appended to the User-Agent.
  static const String userAgentTag = 'BounceFury';

  /// App Store numeric id — empty on Android-only projects.
  static const String storeNumericId = '';

  /// URL of the remote configuration endpoint.
  static String get relayUrl => resolveRelayUrl();

  /// AppsFlyer dev key.
  static String get marketingKey => resolveMarketingKey();

  /// Firebase project number (FCM sender id).
  static String get messagingProjectId => resolveMessagingProject();

  /// Public URL for the privacy policy page.
  static String get privacyPolicyUrl => privacyPolicyPageUrl;

  /// Public URL for the support page.
  static String get supportUrl => supportPageUrl;

  /// Public marketing site.
  static String get marketingHomeUrl => homePageUrl;

  /// Cooldown period before re-prompting for push permission (3 days, in seconds).
  static const int pushPromptCooldownSeconds = 3 * 24 * 60 * 60;

  /// Delay before retrying attribution via GCD if needed.
  static const int attributionRetrySeconds = 5;

  /// Attribution wait timeout on first launch.
  static const Duration firstLaunchAttributionTimeout =
      Duration(seconds: 30);

  /// Attribution wait timeout on returning launches.
  static const Duration returningAttributionTimeout =
      Duration(seconds: 10);

  /// Deep-link resolution timeout.
  static const Duration deepLinkTimeout = Duration(seconds: 5);

  /// Remote config request timeout.
  static const Duration relayRequestTimeout = Duration(seconds: 15);
}
