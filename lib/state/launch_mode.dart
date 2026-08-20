/// Enum representing app experience routing mode.
///
/// • [unknown] — Initial launch state before remote configuration resolution.
/// • [portal]  — Remote interactive web content experience.
/// • [arcade]  — Native arcade gameplay experience.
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
