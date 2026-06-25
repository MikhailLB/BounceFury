import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:appsflyer_sdk/appsflyer_sdk.dart';
import 'package:flutter/foundation.dart';

import '../env/app_facade.dart';
import '../env/marketing_keys.dart';
import 'transport.dart';

/// Wraps the AppsFlyer SDK with three pieces of behaviour the
/// relay payload depends on:
///
/// 1. Captures `onInstallConversionData`, `onAppOpenAttribution`,
///    and the OneLink deep-link callback.
/// 2. When the first conversion callback returns "Organic" (which
///    AppsFlyer occasionally does for paid installs on a fresh
///    boot), waits a few seconds and re-fetches via the GCD REST
///    endpoint; whichever payload arrives second wins.
/// 3. Assembles a merged JSON body for the relay POST, preserving
///    every field the backend wants (don't filter, don't rename).
class MarketingTracker {
  AppsflyerSdk? _sdk;

  Map<String, dynamic>? _installPayload;
  Map<String, dynamic>? _deepLinkPayload;
  Map<String, dynamic>? _resumePayload;

  final Completer<Map<String, dynamic>> _installSignal = Completer();
  final Completer<void> _deepLinkSignal = Completer();

  bool _started = false;

  /// Wires up callbacks and starts the SDK. Idempotent.
  Future<void> start() async {
    if (_started) return;
    _started = true;

    final options = AppsFlyerOptions(
      afDevKey: AppFacade.marketingKey,
      appId: AppFacade.storeNumericId,
      showDebug: kDebugMode,
      timeToWaitForATTUserAuthorization: 10,
    );
    final sdk = AppsflyerSdk(options);
    _sdk = sdk;

    sdk.onInstallConversionData((data) async {
      final payload = _unwrapPayload(data);
      if (payload == null) {
        _completeInstallOnce(<String, dynamic>{});
        return;
      }
      final status = payload['af_status']?.toString();
      if (status == 'Organic') {
        await Future.delayed(
          Duration(seconds: AppFacade.attributionRetrySeconds),
        );
        final refreshed = await _retryViaGcd();
        _installPayload = refreshed ?? payload;
      } else {
        _installPayload = payload;
      }
      _completeInstallOnce(_installPayload ?? <String, dynamic>{});
    });

    sdk.onAppOpenAttribution((data) {
      final payload = _unwrapPayload(data);
      if (payload != null) _resumePayload = payload;
    });

    sdk.onDeepLinking((result) {
      try {
        final click = result.deepLink?.clickEvent;
        if (click != null) {
          _deepLinkPayload = Map<String, dynamic>.from(click as Map);
        }
      } catch (_) {}
      if (!_deepLinkSignal.isCompleted) _deepLinkSignal.complete();
    });

    sdk.initSdk(
      registerConversionDataCallback: true,
      registerOnAppOpenAttributionCallback: true,
      registerOnDeepLinkingCallback: true,
    );
  }

  /// Awaits the install-conversion-data callback. Returns an empty
  /// map on timeout — callers should treat that as "no attribution
  /// captured" and continue without it.
  Future<Map<String, dynamic>> awaitInstall(Duration limit) async {
    return _installSignal.future
        .timeout(limit, onTimeout: () => <String, dynamic>{});
  }

  /// Awaits the deep-link callback. Returns void on timeout.
  Future<void> awaitDeepLink(Duration limit) async {
    await _deepLinkSignal.future.timeout(limit, onTimeout: () {});
  }

  /// Returns the AppsFlyerUID, or null if the SDK isn't ready.
  Future<String?> deviceUid() async {
    if (_sdk == null) return null;
    try {
      return await _sdk!.getAppsFlyerUID();
    } catch (_) {
      return null;
    }
  }

  /// Assembles the JSON body posted to the relay endpoint. Order
  /// matters: install payload first (highest priority), then deep
  /// link, then resume — only filling gaps without overwriting.
  /// Device-side fields are always set last and always overwrite.
  Future<Map<String, dynamic>> assembleRelayPayload({
    required String locale,
    String? pushToken,
  }) async {
    final body = <String, dynamic>{};
    body.addAll(_installPayload ?? <String, dynamic>{});
    _deepLinkPayload?.forEach((k, v) => body.putIfAbsent(k, () => v));
    _resumePayload?.forEach((k, v) => body.putIfAbsent(k, () => v));

    body['af_id'] = await deviceUid() ?? '';
    body['bundle_id'] = AppFacade.bundleId;
    body['os'] = Platform.isAndroid ? 'Android' : 'iOS';
    body['store_id'] = AppFacade.storeBundleId;
    body['locale'] = locale;

    if (pushToken != null && pushToken.isNotEmpty) {
      body['push_token'] = pushToken;
    }
    if (AppFacade.messagingProjectId.isNotEmpty) {
      body['firebase_project_id'] = AppFacade.messagingProjectId;
    }

    if (kDebugMode) {
      debugPrint('[MarketingTracker] payload=${jsonEncode(body)}');
    }
    return body;
  }

  // ─── internal ────────────────────────────────────────────

  void _completeInstallOnce(Map<String, dynamic> payload) {
    if (!_installSignal.isCompleted) _installSignal.complete(payload);
  }

  Map<String, dynamic>? _unwrapPayload(dynamic data) {
    try {
      if (data is Map) {
        final inner = data['payload'];
        if (inner is Map) {
          return Map<String, dynamic>.from(inner);
        }
        return Map<String, dynamic>.from(data);
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>?> _retryViaGcd() async {
    final uid = await deviceUid();
    if (uid == null || uid.isEmpty) return null;
    final url = buildGcdUrl(
      appBundle:
          Platform.isIOS ? AppFacade.storeNumericId : AppFacade.bundleId,
      deviceId: uid,
    );
    if (url.isEmpty) return null;
    if (AppFacade.marketingKey.isEmpty) return null;
    try {
      final response = await transport.get(
        Uri.parse(url),
        headers: {'authorization': 'Bearer ${AppFacade.marketingKey}'},
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) return decoded;
      }
    } catch (_) {}
    return null;
  }
}
