import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'gateway/boot_gateway.dart';
import 'portal/marketing_tracker.dart';
import 'portal/net_sensor.dart';
import 'portal/push_bridge.dart';
import 'portal/relay_client.dart';
import 'portal/transport.dart';
import 'portal/vault.dart';
import 'utils/app_colors.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase + App Check are best-effort during local dev. If the
  // google-services.json hasn't landed yet, we silently skip — the
  // boot gateway will still drive the arcade side correctly.
  try {
    await Firebase.initializeApp();
    await FirebaseAppCheck.instance.activate(
      androidProvider: kDebugMode
          ? AndroidProvider.debug
          : AndroidProvider.playIntegrity,
    );
  } catch (_) {}

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.black,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  await transport.warmUp();

  final vault = Vault();
  await vault.open();

  final sensor = NetSensor();
  final tracker = MarketingTracker();
  final relay = RelayClient(vault);
  final push = PushBridge(vault);

  runApp(BounceFuryApp(
    vault: vault,
    sensor: sensor,
    tracker: tracker,
    relay: relay,
    push: push,
  ));
}

class BounceFuryApp extends StatelessWidget {
  final Vault vault;
  final NetSensor sensor;
  final MarketingTracker tracker;
  final RelayClient relay;
  final PushBridge push;

  const BounceFuryApp({
    super.key,
    required this.vault,
    required this.sensor,
    required this.tracker,
    required this.relay,
    required this.push,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bounce Fury',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.rage,
          secondary: AppColors.accent,
          surface: AppColors.surface,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.backgroundMid,
          foregroundColor: AppColors.text,
          elevation: 0,
        ),
        textTheme: const TextTheme(
          bodyMedium: TextStyle(color: AppColors.text),
          bodySmall: TextStyle(color: AppColors.textDim),
        ),
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
          },
        ),
      ),
      home: BootGateway(
        vault: vault,
        sensor: sensor,
        tracker: tracker,
        relay: relay,
        push: push,
      ),
    );
  }
}
