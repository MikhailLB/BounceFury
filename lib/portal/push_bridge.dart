import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'transport.dart';
import 'vault.dart';

/// Top-level entry the FlutterEngine calls from the OS isolate
/// when a push lands in the background. Must be a free function
/// annotated with `vm:entry-point` so tree-shaking keeps it.
@pragma('vm:entry-point')
Future<void> _arrivedInBackground(RemoteMessage message) async {
  // OS displays the system notification — nothing else to do here.
}

typedef PushUrlHandler = void Function(String url);

/// Firebase Messaging + flutter_local_notifications wrapper.
///
/// Push URL routing rules (intentional, per spec):
///   • App killed when tap arrives → persist URL in vault,
///     boot gateway reads it on next launch.
///   • App backgrounded when tap arrives → fire [onPushTarget] live.
///   • App foregrounded when push arrives → render a local
///     notification; tap → fire [onPushTarget] live.
class PushBridge {
  static const String channelId = 'bf_alerts_v1';
  static const String channelName = 'Bounce Fury Alerts';
  static const String iconResource = '@drawable/ic_notification';

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  final Vault _vault;

  FirebaseMessaging? _firebase;
  String? _token;
  bool _wired = false;

  PushUrlHandler? onPushTarget;
  void Function(String newToken)? onTokenRotated;

  PushBridge(this._vault);

  String? get token => _token;

  Future<void> wire() async {
    if (_wired) return;
    try {
      await Firebase.initializeApp();
      _firebase = FirebaseMessaging.instance;

      FirebaseMessaging.onBackgroundMessage(_arrivedInBackground);

      await _setupLocal();

      _token = await _firebase!.getToken();

      _firebase!.onTokenRefresh.listen((value) {
        _token = value;
        onTokenRotated?.call(value);
      });

      FirebaseMessaging.onMessage.listen(_renderForeground);
      FirebaseMessaging.onMessageOpenedApp.listen(_handleWarmTap);

      final cold = await _firebase!.getInitialMessage();
      if (cold != null) {
        await _handleColdTap(cold);
      }

      _wired = true;
    } catch (_) {
      // Firebase wasn't configured (no google-services.json yet).
      // App keeps running — push is a nice-to-have, not required.
    }
  }

  Future<bool> requestPermission() async {
    if (_firebase == null) return false;
    final settings = await _firebase!.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );
    final status = settings.authorizationStatus;
    final granted = status == AuthorizationStatus.authorized ||
        status == AuthorizationStatus.provisional;
    await _vault.setPushGranted(granted);
    if (status == AuthorizationStatus.denied) {
      // Android will refuse to show the dialog again — stop
      // pestering the user on the promo screen.
      await _vault.markPushOsDenied();
    }
    return granted;
  }

  // ─── internal ────────────────────────────────────────────

  Future<void> _setupLocal() async {
    const android = AndroidInitializationSettings(iconResource);
    const ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _local.initialize(
      const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload == null) return;
        try {
          final decoded = jsonDecode(payload);
          if (decoded is Map<String, dynamic>) {
            final url = decoded['url']?.toString();
            if (url != null && url.isNotEmpty) {
              onPushTarget?.call(url);
            }
          }
        } catch (_) {}
      },
    );

    if (Platform.isAndroid) {
      final androidPlugin =
          _local.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          channelId,
          channelName,
          description: 'Alerts and offers from Bounce Fury',
          importance: Importance.high,
        ),
      );
    }
  }

  Future<void> _renderForeground(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;
    if (!Platform.isAndroid) return;

    final imageUrl = notification.android?.imageUrl;
    AndroidNotificationDetails details;

    if (imageUrl != null && imageUrl.isNotEmpty) {
      final bytes = await _downloadBytes(imageUrl);
      if (bytes != null) {
        details = AndroidNotificationDetails(
          channelId,
          channelName,
          importance: Importance.high,
          priority: Priority.high,
          icon: iconResource,
          styleInformation: BigPictureStyleInformation(
            ByteArrayAndroidBitmap(bytes),
            largeIcon: const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
          ),
        );
      } else {
        details = _basicAndroidDetails();
      }
    } else {
      details = _basicAndroidDetails();
    }

    final payload =
        message.data.isNotEmpty ? jsonEncode(message.data) : null;

    await _local.show(
      notification.hashCode,
      notification.title,
      notification.body,
      NotificationDetails(android: details),
      payload: payload,
    );
  }

  AndroidNotificationDetails _basicAndroidDetails() =>
      const AndroidNotificationDetails(
        channelId,
        channelName,
        importance: Importance.high,
        priority: Priority.high,
        icon: iconResource,
      );

  Future<void> _handleColdTap(RemoteMessage message) async {
    final url = message.data['url']?.toString();
    if (url != null && url.isNotEmpty) {
      await _vault.writePendingPushTarget(url);
    }
  }

  void _handleWarmTap(RemoteMessage message) {
    final url = message.data['url']?.toString();
    if (url != null && url.isNotEmpty) {
      onPushTarget?.call(url);
    }
  }

  Future<Uint8List?> _downloadBytes(String url) async {
    try {
      final response =
          await transport.get(Uri.parse(url)).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) return response.bodyBytes;
    } catch (_) {}
    return null;
  }
}
