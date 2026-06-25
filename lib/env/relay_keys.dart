import '../cipher/codec_box.dart';

// ============================================================
// RELAY KEYS — encoded config endpoint URL
// ============================================================
// The decision endpoint that returns `{ok, url, expires}` is
// stored split into two byte arrays so a `strings` scan over
// the APK never sees the full URL.
//
// To rotate after a codec seed change, run:
//   dart run tool/encode_secrets.dart
// and paste the output below.
// ============================================================

/// Decoded full URL of the decision endpoint (POST, JSON).
String resolveRelayUrl() {
  if (_relayHostBytes.isEmpty) return '';
  return unbox(_relayHostBytes) + unbox(_relayPathBytes);
}

// relayHostBytes (decodes to: https://bouncefury.com)
const List<int> _relayHostBytes = <int>[
  0xd4, 0x28, 0xb7, 0x7b, 0x18, 0x46, 0x66, 0xb7, 0x9a, 0x77,
  0xda, 0x3b, 0xeb, 0x47, 0x0e, 0xd6, 0x72, 0xba, 0x63, 0xc7,
  0x8a, 0x3b,
];

// relayPathBytes (decodes to: /config.php)
const List<int> _relayPathBytes = <int>[
  0x93, 0x3f, 0xac, 0x65, 0x0d, 0x15, 0x2e, 0xb6, 0x88, 0x70,
  0xdf,
];
