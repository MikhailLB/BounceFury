/// Tri-state that records how the app should boot after the user
/// has been classified by the backend.
///
/// • [unknown] — first launch, no decision yet.
/// • [portal]  — backend handed us a content URL; show the
///               full-screen WebView shell (gray side).
/// • [arcade]  — backend declined or attribution failed; play the
///               native game (white side).
enum LaunchMode {
  portal,
  arcade,
  unknown;

  static LaunchMode parse(String? raw) {
    switch (raw) {
      case 'portal':
        return LaunchMode.portal;
      case 'arcade':
        return LaunchMode.arcade;
      default:
        return LaunchMode.unknown;
    }
  }

  String encode() {
    switch (this) {
      case LaunchMode.portal:
        return 'portal';
      case LaunchMode.arcade:
        return 'arcade';
      case LaunchMode.unknown:
        return 'unknown';
    }
  }
}
