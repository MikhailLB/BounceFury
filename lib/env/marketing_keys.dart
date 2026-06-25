import '../cipher/codec_box.dart';

// ============================================================
// MARKETING KEYS — AppsFlyer dev key, Firebase sender id, GCD URL
// ============================================================
// All sensitive values arrive here as byte arrays — emit them
// from tool/encode_secrets.dart and paste below.
//
// While the marketing dev key and messaging project number are
// still unset (empty arrays), the runtime falls back to empty
// strings and the gray-flow logic gracefully degrades to the
// game side.
// ============================================================

/// AppsFlyer dev key fed to AppsflyerSdk.
String resolveMarketingKey() {
  if (_marketingDevKeyBytes.isEmpty) return '';
  return unbox(_marketingDevKeyBytes);
}

/// Firebase Cloud Messaging sender id (project number).
String resolveMessagingProject() {
  if (_messagingProjectBytes.isEmpty) return '';
  return unbox(_messagingProjectBytes);
}

/// Builds the GCD (Get Conversion Data) endpoint used to recover
/// real attribution after AppsFlyer falsely reports "Organic".
/// Returns an empty string if either fragment is missing.
String buildGcdUrl({
  required String appBundle,
  required String deviceId,
}) {
  if (_gcdHostBytes.isEmpty || _gcdPathBytes.isEmpty) return '';
  final base = unbox(_gcdHostBytes) + unbox(_gcdPathBytes);
  return '$base$appBundle?app_id=$appBundle&device_id=$deviceId';
}

// marketingDevKeyBytes (decoded: AppsFlyer dev key for Bounce Fury).
const List<int> _marketingDevKeyBytes = <int>[
  0x89, 0x2f, 0xbb, 0x65, 0x2d, 0x2b, 0x1a, 0xd5, 0xa0, 0x73,
  0xcc, 0x63, 0xb1, 0x75, 0x0b, 0xce, 0x48, 0x8e, 0x3c, 0xc2,
  0x97, 0x11,
];

// messagingProjectBytes (decoded: Firebase project number from
// android/app/google-services.json → project_info.project_number).
const List<int> _messagingProjectBytes = <int>[
  0x84, 0x65, 0xfb, 0x3d, 0x5a, 0x49, 0x7f, 0xaa, 0xcc, 0x29,
  0x9d, 0x60,
];

// gcdHostBytes (decodes to: https://gcdsdk.appsflyer.com)
const List<int> _gcdHostBytes = <int>[
  0xd4, 0x28, 0xb7, 0x7b, 0x18, 0x46, 0x66, 0xb7, 0x9f, 0x7b,
  0xcb, 0x26, 0xec, 0x49, 0x46, 0xc2, 0x70, 0xb3, 0x3e, 0xc2,
  0x89, 0x2f, 0x2c, 0xd8, 0x92, 0x3f, 0xac, 0x66,
];

// gcdPathBytes (decodes to: /install_data/v4.0/)
const List<int> _gcdPathBytes = <int>[
  0x93, 0x35, 0xad, 0x78, 0x1f, 0x1d, 0x25, 0xf4, 0xa7, 0x7c,
  0xce, 0x21, 0xe9, 0x0d, 0x1e, 0x97, 0x2e, 0xf3, 0x62,
];
