import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';

/// Connectivity probe with the pitfalls-checklist fixes baked in:
///
/// • VPN, ethernet, bluetooth and "other" are treated as real
///   connectivity (a plain wifi/mobile filter falsely flags VPN
///   users as offline for the few hundred ms that the tunnel takes
///   to come up).
/// • DNS lookup uses a 7-second ceiling so VPN tunnels with slow
///   DNS resolution don't trip a false-negative — real "no route"
///   cases still throw a SocketException instantly.
class NetSensor {
  static const Set<ConnectivityResult> _realInterfaces = {
    ConnectivityResult.wifi,
    ConnectivityResult.mobile,
    ConnectivityResult.ethernet,
    ConnectivityResult.vpn,
    ConnectivityResult.bluetooth,
    ConnectivityResult.other,
  };

  static const Duration _dnsTimeout = Duration(seconds: 7);
  static const List<String> _probeHosts = [
    'cloudflare.com',
    'apple.com',
    'google.com',
  ];

  final Connectivity _conn = Connectivity();

  Stream<List<ConnectivityResult>> get statusStream =>
      _conn.onConnectivityChanged;

  /// Snapshot probe: hardware interface present + at least one DNS
  /// answer.
  Future<bool> isOnline() async {
    final results = await _conn.checkConnectivity();
    if (!results.any(_realInterfaces.contains)) return false;
    for (final host in _probeHosts) {
      try {
        final answer = await InternetAddress.lookup(host).timeout(_dnsTimeout);
        if (answer.isNotEmpty && answer.first.rawAddress.isNotEmpty) {
          return true;
        }
      } on SocketException catch (_) {
        // Try the next host — current one didn't resolve.
        continue;
      } catch (_) {
        continue;
      }
    }
    return false;
  }
}
