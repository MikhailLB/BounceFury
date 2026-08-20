import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bounce_fury/env/app_facade.dart';
import 'package:bounce_fury/env/marketing_keys.dart';
import 'package:bounce_fury/env/relay_keys.dart';
import 'package:bounce_fury/game/game_constants.dart';
import 'package:bounce_fury/gateway/boot_gateway.dart';
import 'package:bounce_fury/models/player_data.dart';
import 'package:bounce_fury/models/skins.dart';
import 'package:bounce_fury/portal/marketing_tracker.dart';
import 'package:bounce_fury/portal/net_sensor.dart';
import 'package:bounce_fury/portal/push_bridge.dart';
import 'package:bounce_fury/portal/relay_client.dart';
import 'package:bounce_fury/portal/transport.dart';
import 'package:bounce_fury/portal/vault.dart';
import 'package:bounce_fury/state/launch_mode.dart';
import 'package:bounce_fury/state/relay_reply.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LaunchMode & State Serialization', () {
    test('LaunchMode parses valid and fallback values correctly', () {
      expect(LaunchMode.parse('portal'), LaunchMode.portal);
      expect(LaunchMode.parse('arcade'), LaunchMode.arcade);
      expect(LaunchMode.parse('unknown'), LaunchMode.unknown);
      expect(LaunchMode.parse(null), LaunchMode.unknown);
      expect(LaunchMode.parse('invalid_value'), LaunchMode.unknown);
    });

    test('LaunchMode encodes to exact contract strings', () {
      expect(LaunchMode.portal.encode(), 'portal');
      expect(LaunchMode.arcade.encode(), 'arcade');
      expect(LaunchMode.unknown.encode(), 'unknown');
    });

    test('RelayReply parses JSON payload as per backend contract', () {
      final successJson = {
        'ok': true,
        'url': 'https://example.com/target?clickid=123',
        'expires': 1750000000,
        'message': 'approved',
      };
      final reply = RelayReply.fromJson(successJson);
      expect(reply.ok, isTrue);
      expect(reply.target, 'https://example.com/target?clickid=123');
      expect(reply.expiresAt, 1750000000);
      expect(reply.note, 'approved');

      final emptyJson = <String, dynamic>{};
      final emptyReply = RelayReply.fromJson(emptyJson);
      expect(emptyReply.ok, isFalse);
      expect(emptyReply.target, isNull);
      expect(emptyReply.expiresAt, isNull);
      expect(emptyReply.note, isNull);

      final fail = const RelayReply.failure('timeout');
      expect(fail.ok, isFalse);
      expect(fail.note, 'timeout');
    });
  });

  group('AppFacade & Decoded Endpoints', () {
    test('AppFacade static constants match exact expected parameters', () {
      expect(AppFacade.bundleId, 'com.furybounce.bouncefury');
      expect(AppFacade.storeBundleId, 'com.furybounce.bouncefury');
      expect(AppFacade.displayName, 'Bounce Fury');
      expect(AppFacade.userAgentTag, 'BounceFury');
      expect(AppFacade.storeNumericId, '');
      expect(AppFacade.pushPromptCooldownSeconds, 3 * 24 * 60 * 60);
      expect(AppFacade.attributionRetrySeconds, 5);
      expect(AppFacade.firstLaunchAttributionTimeout, const Duration(seconds: 30));
      expect(AppFacade.returningAttributionTimeout, const Duration(seconds: 10));
      expect(AppFacade.deepLinkTimeout, const Duration(seconds: 5));
      expect(AppFacade.relayRequestTimeout, const Duration(seconds: 15));
    });

    test('Decoded secrets match baseline expected strings', () {
      final relayUrl = AppFacade.relayUrl;
      expect(relayUrl, 'https://bouncefury.com/config.php');
      expect(resolveRelayUrl(), 'https://bouncefury.com/config.php');

      final afDevKey = resolveMarketingKey();
      expect(afDevKey, '5sxnFWSMXkc69WcmHMqfrG');

      final messagingProjectId = resolveMessagingProject();
      expect(messagingProjectId, '898615624125');

      final gcdUrl = buildGcdUrl(appBundle: 'com.furybounce.bouncefury', deviceId: 'test_uid_123');
      expect(
        gcdUrl,
        'https://gcdsdk.appsflyer.com/install_data/v4.0/com.furybounce.bouncefury?app_id=com.furybounce.bouncefury&device_id=test_uid_123',
      );
    });
  });

  group('Transport & User-Agent', () {
    test('Transport warmUp assembles User-Agent with app id suffix', () async {
      await transport.warmUp();
      final ua = transport.userAgent;
      expect(ua, contains('appid/com.furybounce.bouncefury'));
      expect(ua, contains('appname/BounceFury'));
      expect(ua, contains('537.36'));
    });
  });

  group('Vault & Cooldown Logic', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('Vault initializes with default values', () async {
      final vault = Vault();
      await vault.open();

      expect(vault.launchMode, LaunchMode.unknown);
      expect(vault.pushGranted, isFalse);
      expect(vault.pushOsDenied, isFalse);
      expect(vault.shouldShowPushPrompt(), isTrue);
      expect(vault.isTargetExpired, isTrue);
    });

    test('Vault stores and retrieves launchMode', () async {
      final vault = Vault();
      await vault.open();

      await vault.setLaunchMode(LaunchMode.portal);
      expect(vault.launchMode, LaunchMode.portal);

      await vault.setLaunchMode(LaunchMode.arcade);
      expect(vault.launchMode, LaunchMode.arcade);
    });

    test('Vault prompt cooldown logic obeys 3-day cooldown and OS denial', () async {
      final vault = Vault();
      await vault.open();

      final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      await vault.setPromptCooldownUntil(nowSec + 1000);
      expect(vault.shouldShowPushPrompt(), isFalse);

      await vault.setPromptCooldownUntil(nowSec - 10);
      expect(vault.shouldShowPushPrompt(), isTrue);

      await vault.setPushGranted(true);
      expect(vault.shouldShowPushPrompt(), isFalse);

      await vault.setPushGranted(false);
      await vault.markPushOsDenied();
      expect(vault.shouldShowPushPrompt(), isFalse);
    });
  });

  group('MarketingTracker Payload Assembly', () {
    test('assembleRelayPayload builds complete payload map with device fields', () async {
      final tracker = MarketingTracker();
      final payload = await tracker.assembleRelayPayload(
        locale: 'en_US',
        pushToken: 'fcm_sample_token_123',
      );

      expect(payload['bundle_id'], 'com.furybounce.bouncefury');
      expect(payload['store_id'], 'com.furybounce.bouncefury');
      expect(payload['locale'], 'en_US');
      expect(payload['push_token'], 'fcm_sample_token_123');
      expect(payload['firebase_project_id'], '898615624125');
    });
  });

  group('BootGateway & UI Components', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    testWidgets('BootGateway builds properly with direct imports', (tester) async {
      final vault = Vault();
      await vault.open();
      final sensor = NetSensor();
      final tracker = MarketingTracker();
      final relay = RelayClient(vault);
      final push = PushBridge(vault);

      await tester.pumpWidget(
        MaterialApp(
          home: BootGateway(
            vault: vault,
            sensor: sensor,
            tracker: tracker,
            relay: relay,
            push: push,
          ),
        ),
      );

      expect(find.byType(BootGateway), findsOneWidget);
    });
  });

  group('Game Mechanics & Player Progression', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('Game constants retain exact gameplay parameters', () {
      expect(GameConstants.ballRadius, 18.0);
      expect(GameConstants.baseSpeed, 420.0);
      expect(GameConstants.maxFury, 10.0);
      expect(GameConstants.furyPerBounce, 1.0);
      expect(GameConstants.rageModeThreshold, 10);
      expect(GameConstants.rageSpeedMultiplier, 1.6);
      expect(GameConstants.baseDamage, 1.0);
      expect(GameConstants.rageExplosionRadius, 80.0);
      expect(GameConstants.levels.length, 9);
    });

    test('PlayerData upgrade formulas and multipliers match baseline', () {
      final player = PlayerData(
        ballSpeed: 3,
        ballDamage: 2,
        explosionRadius: 4,
        startFury: 5,
      );

      expect(player.speedMultiplier, 1.0 + (3 - 1) * 0.2); // 1.4
      expect(player.damageMultiplier, 1.0 + (2 - 1) * 0.25); // 1.25
      expect(player.explosionMultiplier, 1.0 + (4 - 1) * 0.3); // 1.9
      expect(player.startFuryAmount, (5 - 1) * 0.1); // 0.4
      expect(player.upgradeCost, 100);
    });

    test('Skins catalog contains 4 standard skins with id 0 default', () {
      expect(Skins.all.length, greaterThanOrEqualTo(4));
      expect(Skins.all[0].id, 0);
      expect(Skins.all[0].name, 'Energy');
      expect(Skins.all[0].price, 0);
    });
  });
}
