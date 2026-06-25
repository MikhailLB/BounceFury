import 'external_pages.dart';
import 'marketing_keys.dart';
import 'relay_keys.dart';

/// Static facade over every cross-cutting app constant.
///
/// Anywhere in the gray-flow code that needs the bundle id, the
/// decoded relay URL, or push retry timing should reach for this
/// class — never read from the env modules directly. That single
/// indirection keeps the touch points predictable when this
/// template is reused on a sibling project.
class AppFacade {
  static const String bundleId = 'com.furybounce.bouncefury';

  static const String storeBundleId = bundleId;

  static const String displayName = 'Bounce Fury';

  /// Short, space-free token appended to the User-Agent.
  static const String userAgentTag = 'BounceFury';

  /// App Store numeric id — empty on Android-only projects.
  static const String storeNumericId = '';

  /// Lazily-decoded URL of the decision endpoint.
  static String get relayUrl => resolveRelayUrl();

  /// Lazily-decoded AppsFlyer dev key.
  static String get marketingKey => resolveMarketingKey();

  /// Lazily-decoded Firebase project number (FCM sender id).
  static String get messagingProjectId => resolveMessagingProject();

  /// Public URL pointed at the privacy policy page.
  static String get privacyPolicyUrl => privacyPolicyPageUrl;

  /// Public URL pointed at the support page.
  static String get supportUrl => supportPageUrl;

  /// Public marketing site.
  static String get marketingHomeUrl => homePageUrl;

  /// How long to wait before re-asking for the push permission
  /// after the user dismisses the prompt (3 days, in seconds).
  static const int pushPromptCooldownSeconds = 3 * 24 * 60 * 60;

  /// Delay before retrying attribution via GCD when AppsFlyer
  /// claims a paid install was Organic.
  static const int attributionRetrySeconds = 5;

  /// Soft cap on the attribution wait on first launch.
  static const Duration firstLaunchAttributionTimeout =
      Duration(seconds: 30);

  /// Soft cap on the attribution wait on returning launches.
  static const Duration returningAttributionTimeout =
      Duration(seconds: 10);

  /// Soft cap on the deferred-deep-link wait.
  static const Duration deepLinkTimeout = Duration(seconds: 5);

  /// Soft cap on the relay POST.
  static const Duration relayRequestTimeout = Duration(seconds: 15);
}
