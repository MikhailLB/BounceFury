import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bounce_fury/main.dart';
import 'package:bounce_fury/portal/marketing_tracker.dart';
import 'package:bounce_fury/portal/net_sensor.dart';
import 'package:bounce_fury/portal/push_bridge.dart';
import 'package:bounce_fury/portal/relay_client.dart';
import 'package:bounce_fury/portal/vault.dart';

/// Smoke test — verifies the BounceFuryApp shell still wires up
/// the boot gateway without throwing at construction time.
/// Real network behaviour is not exercised here; the test only
/// asserts that the root widget tree builds.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('App smoke test', (WidgetTester tester) async {
    final vault = Vault();
    final sensor = NetSensor();
    final tracker = MarketingTracker();
    final relay = RelayClient(vault);
    final push = PushBridge(vault);

    await tester.pumpWidget(BounceFuryApp(
      vault: vault,
      sensor: sensor,
      tracker: tracker,
      relay: relay,
      push: push,
    ));

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
