import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:http/http.dart' as http;

import '../env/app_facade.dart';

/// Shared HTTP client providing consistent User-Agent headers and network transport.
class Transport extends http.BaseClient {
  Transport._internal();

  static final Transport instance = Transport._internal();

  final http.Client _client = http.Client();
  String _userAgent = 'Mozilla/5.0';
  bool _ready = false;

  /// Reads device info and assembles the User-Agent string.
  /// Safe to call multiple times — subsequent calls are no-ops.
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
    const chrome = _chromeFragment;
    const webkit = _webkitFragment;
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
      // Fallback in case of device probe failure.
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

  static const String _chromeFragment = '132.0.6834.163';
  static const String _webkitFragment = '537.36';
}

/// Top-level singleton shortcut for HTTP requests.
final Transport transport = Transport.instance;
