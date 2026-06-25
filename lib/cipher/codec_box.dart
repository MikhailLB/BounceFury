import 'dart:typed_data';

// ============================================================
// CODEC BOX — String deobfuscator for sensitive constants
// ============================================================
// Sensitive constants in this project (config endpoint host,
// AppsFlyer dev key, Firebase project number, Chrome version
// fragments for User-Agent) are stored as integer arrays
// instead of plain string literals so they never appear as
// recognisable strings in the compiled APK.
//
// Algorithm (project-specific — different from any other
// gray-flow app in this developer account):
//   1. A small ASCII phrase below seeds an LCG that derives
//      a 24-byte stream.
//   2. unbox(bytes) XORs each input byte with the stream at a
//      positionally-rotated index, then returns the UTF-8 string.
//
// To rotate the seed for a fresh fingerprint:
//   1. Replace the bytes in _streamSeed with any new short
//      ASCII phrase (5-14 chars).
//   2. Re-run `dart run tool/encode_secrets.dart` to regenerate
//      every byte array used by env/* and portal/transport.dart.
// ============================================================

// Seed bytes for BounceFury. Distinct per project.
// ASCII for "fury9px-bnc" (do not mention what it spells).
const List<int> _streamSeed = <int>[
  0x66, 0x75, 0x72, 0x79, 0x39, 0x70, 0x78, 0x2D, 0x62, 0x6E, 0x63,
];

const int _streamLen = 24;

Uint8List _buildStream() {
  if (_streamSeed.isEmpty) return Uint8List(_streamLen);

  // Hash seed bytes into a 32-bit state.
  var state = 0x9E3779B1;
  for (final b in _streamSeed) {
    state = ((state ^ b) * 0x85EBCA77) & 0xFFFFFFFF;
    state = (state ^ (state >> 13)) & 0xFFFFFFFF;
  }

  // Derive a 24-byte keystream using a different LCG than the
  // template (multiplier 0xC2B2AE35, adder 0xCBF29CE4).
  final out = Uint8List(_streamLen);
  var v = state == 0 ? 0xDEADBEEF : state;
  for (var i = 0; i < _streamLen; i++) {
    v = (v * 0xC2B2AE35 + 0xCBF29CE4) & 0xFFFFFFFF;
    out[i] = ((v >> 11) ^ (v >> 3)) & 0xFF;
  }
  return out;
}

final Uint8List _stream = _buildStream();

/// Returns the rotated stream index for position [i].
/// Splitting the rotation into its own function keeps the
/// math out of `unbox`, which makes the call sites shorter.
int _rotate(int i) => ((i * 5) + 11) % _streamLen;

/// Decodes a previously encoded byte array back to a UTF-8 string.
/// The matching encoder lives in `tool/encode_secrets.dart`.
String unbox(List<int> data) {
  if (data.isEmpty) return '';
  final out = Uint8List(data.length);
  for (var i = 0; i < data.length; i++) {
    out[i] = data[i] ^ _stream[_rotate(i)];
  }
  return String.fromCharCodes(out);
}
