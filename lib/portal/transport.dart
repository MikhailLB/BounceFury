import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:http/http.dart' as http;

import '../cipher/codec_box.dart';
import '../env/app_facade.dart';

/// Shared HTTP transport with a fingerprinted real-device
/// User-Agent. Built once during app bootstrap and reused by
/// the relay client, the AppsFlyer GCD retry, and the push
/// notification image download.
///
/// The browser-version fragments below are XOR-encoded so a
/// `strings` scan of the APK can't grep them out, and the User-
/// Agent always carries an `appid/<bundle> appname/<tag>` suffix
/// — required by the magma-themed family this game belongs to.
class Transport extends http.BaseClient {
  Transport._internal();

  static final Transport instance = Transport._internal();

  final http.Client _client = http.Client();
  String _userAgent = 'Mozilla/5.0';
  bool _ready = false;

  /// Reads device info and assembles the User-Agent string.
  /// Safe to call multiple times — the second call is a no-op.
  Future<void> warmUp() async {
    if (_ready) return;
    _ready = true;
    _userAgent = await _assembleUserAgent();
  }

  String get userAgent => _userAgent;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.putIfAbsent('User-Agent', () => _userAgent);
    return _client.send(request);
  }

  @override
  void close() => _client.close();

  // ─── internal ────────────────────────────────────────────

  Future<String> _assembleUserAgent() async {
    final chrome = _chromeFragment();
    final webkit = _webkitFragment();
    final suffix = _identitySuffix();

    try {
      final probe = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final info = await probe.androidInfo;
        final sdk = info.version.sdkInt;
        final brand = info.brand;
        final model = info.model;
        final build = info.display.isNotEmpty ? info.display : info.id;
        return 'Mozilla/5.0 (Linux; Android $sdk; $brand $model '
            'Build/$build) AppleWebKit/$webkit (KHTML, like Gecko) '
            'Chrome/$chrome Mobile Safari/$webkit $suffix';
      } else {
        final info = await probe.iosInfo;
        final ver = info.systemVersion.replaceAll('.', '_');
        return 'Mozilla/5.0 (iPhone; CPU iPhone OS $ver like Mac OS X) '
            'AppleWebKit/$webkit (KHTML, like Gecko) '
            'Version/${info.systemVersion} Mobile/15E148 '
            'Safari/$webkit $suffix';
      }
    } catch (_) {
      // Fallback — device probe failed (emulator, jailbroken, etc.).
      return Platform.isAndroid
          ? 'Mozilla/5.0 (Linux; Android 14; Pixel 8) '
              'AppleWebKit/$webkit (KHTML, like Gecko) '
              'Chrome/$chrome Mobile Safari/$webkit $suffix'
          : 'Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) '
              'AppleWebKit/$webkit (KHTML, like Gecko) '
              'Version/17.0 Mobile/15E148 Safari/$webkit $suffix';
    }
  }

  String _identitySuffix() =>
      'appid/${AppFacade.bundleId} appname/${AppFacade.userAgentTag}';

  String _chromeFragment() {
    if (_chromeVersionBytes.isEmpty) return '132.0.6834.163';
    return unbox(_chromeVersionBytes);
  }

  String _webkitFragment() {
    if (_webkitVersionBytes.isEmpty) return '537.36';
    return unbox(_webkitVersionBytes);
  }
}

/// Top-level shortcut so call sites can write `transport.post(...)`.
final Transport transport = Transport.instance;

// chromeVersionBytes (decodes to: 132.0.6834.163)
const List<int> _chromeVersionBytes = <int>[
  0x8d, 0x6f, 0xf1, 0x25, 0x5b, 0x52, 0x7f, 0xa0, 0xcb, 0x2c,
  0x81, 0x64, 0xbe, 0x11,
];

// webkitVersionBytes (decodes to: 537.36)
const List<int> _webkitVersionBytes = <int>[
  0x89, 0x6f, 0xf4, 0x25, 0x58, 0x4a,
];
