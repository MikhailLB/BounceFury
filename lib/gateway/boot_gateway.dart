import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../env/app_facade.dart';
import '../models/player_data.dart';
import '../portal/marketing_tracker.dart';
import '../portal/net_sensor.dart';
import '../portal/push_bridge.dart';
import '../portal/relay_client.dart';
import '../portal/vault.dart';
import '../screens/menu_screen.dart';
import '../state/launch_mode.dart';
import 'offline_screen.dart';
import 'portal_stage.dart' deferred as portal;
import 'push_prompt_screen.dart';

/// Boot orchestrator.
///
/// Drives the gray-flow state machine while showing a project-
/// specific full-bleed loading image (portrait+landscape variants).
/// At the end of the flow, hands control to either:
///   • [PortalStage] / [PushPromptScreen] — gray side
///   • [MenuScreen]                       — arcade (white) side
class BootGateway extends StatefulWidget {
  final Vault vault;
  final NetSensor sensor;
  final MarketingTracker tracker;
  final RelayClient relay;
  final PushBridge push;

  const BootGateway({
    super.key,
    required this.vault,
    required this.sensor,
    required this.tracker,
    required this.relay,
    required this.push,
  });

  @override
  State<BootGateway> createState() => _BootGatewayState();
}

class _BootGatewayState extends State<BootGateway>
    with TickerProviderStateMixin {
  // Pulses the bar's glow + the loading dots.
  late final AnimationController _glowCtrl;

  // Visual progress bar. Creeps from 0 → ~0.92 over a few seconds
  // with an ease-out curve so it always looks like *something* is
  // happening, then jumps the rest of the way the moment the
  // gateway is about to navigate away.
  late final AnimationController _barCtrl;
  static const double _barCreepCeiling = 0.92;

  // Animated "Loading", "Loading.", "Loading..", "Loading..." cycle.
  // Driven by its own controller so the dot cadence is independent
  // of the bar fill animation.
  late final AnimationController _dotsCtrl;

  bool _routed = false;

  @override
  void initState() {
    super.initState();
    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _barCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5500),
      lowerBound: 0.0,
      upperBound: 1.0,
    );
    // Ease-out via the curve we apply on read-out, but the
    // controller itself stops at the creep ceiling.
    _barCtrl.animateTo(
      _barCreepCeiling,
      duration: const Duration(milliseconds: 5500),
      curve: Curves.easeOutCubic,
    );

    _dotsCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();

    _drive();
  }

  /// Snaps the bar to 1.0 in one short, snappy beat right before
  /// navigation — this is the only moment the bar fills completely.
  Future<void> _flushBar() async {
    _barCtrl.stop();
    await _barCtrl.animateTo(
      1.0,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutQuart,
    );
    // Brief settle so the user actually sees the 100% state.
    await Future.delayed(const Duration(milliseconds: 120));
  }

  @override
  void dispose() {
    widget.push.onTokenRotated = null;
    _glowCtrl.dispose();
    _barCtrl.dispose();
    _dotsCtrl.dispose();
    super.dispose();
  }

  Future<void> _drive() async {
    widget.push.onTokenRotated = _onTokenRotated;
    await widget.push.wire();

    final mode = widget.vault.launchMode;

    switch (mode) {
      case LaunchMode.portal:
        await _runPortalReturning();
        break;
      case LaunchMode.arcade:
        await _runArcadeReturning();
        break;
      case LaunchMode.unknown:
        await _runFirstLaunch();
        break;
    }
  }

  Future<void> _runFirstLaunch() async {
    if (!await widget.sensor.isOnline()) {
      if (!mounted) return;
      _jumpToOffline();
      return;
    }

    await widget.tracker.start();

    await Future.wait([
      widget.tracker.awaitInstall(AppFacade.firstLaunchAttributionTimeout),
      widget.tracker.awaitDeepLink(AppFacade.deepLinkTimeout),
    ]);

    final body = await widget.tracker.assembleRelayPayload(
      locale: _locale(),
      pushToken: widget.push.token,
    );
    final reply = await widget.relay.dispatch(body);

    if (reply.ok && reply.target != null && reply.target!.isNotEmpty) {
      await widget.vault.setLaunchMode(LaunchMode.portal);
      await _jumpToPortal(reply.target!);
    } else {
      await widget.vault.setLaunchMode(LaunchMode.arcade);
      await _jumpToArcade();
    }
  }

  Future<void> _runPortalReturning() async {
    if (!await widget.sensor.isOnline()) {
      if (!mounted) return;
      _jumpToOffline();
      return;
    }

    // Push tap on a cold start has the absolute highest priority.
    final pending = await widget.vault.takePendingPushTarget();
    if (pending != null) {
      await _jumpToPortal(pending);
      return;
    }

    final cached = await widget.relay.cachedTarget();

    await widget.tracker.start();
    await Future.wait([
      widget.tracker.awaitInstall(AppFacade.returningAttributionTimeout),
      widget.tracker.awaitDeepLink(AppFacade.deepLinkTimeout),
    ]);

    final body = await widget.tracker.assembleRelayPayload(
      locale: _locale(),
      pushToken: widget.push.token,
    );
    final reply = await widget.relay.dispatch(body);

    if (reply.ok && reply.target != null && reply.target!.isNotEmpty) {
      await _jumpToPortal(reply.target!);
      return;
    }
    if (cached != null && cached.isNotEmpty) {
      await _jumpToPortal(cached);
      return;
    }
    if (!mounted) return;
    _jumpToOffline();
  }

  Future<void> _runArcadeReturning() async {
    // No network needed — short visual pause so the loading screen
    // isn't just a flash.
    await Future.delayed(const Duration(milliseconds: 650));
    await _jumpToArcade();
  }

  String _locale() => Platform.localeName.replaceAll('-', '_');

  Future<void> _onTokenRotated(String newToken) async {
    final body = await widget.tracker.assembleRelayPayload(
      locale: _locale(),
      pushToken: newToken,
    );
    widget.relay.dispatch(body);
  }

  // ─── navigation ──────────────────────────────────────────

  Future<void> _jumpToPortal(String url) async {
    if (_routed) return;
    _routed = true;
    await portal.loadLibrary();
    await portal.warmPortalEngine();
    await _flushBar();
    if (!mounted) return;
    if (widget.vault.shouldShowPushPrompt()) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => PushPromptScreen(
            vault: widget.vault,
            push: widget.push,
            sensor: widget.sensor,
            portalUrl: url,
          ),
        ),
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => portal.PortalStage(
            initialUrl: url,
            vault: widget.vault,
            push: widget.push,
            sensor: widget.sensor,
          ),
        ),
      );
    }
  }

  Future<void> _jumpToArcade() async {
    if (_routed) return;
    _routed = true;
    // Lock to portrait for the arcade game (matches the original
    // BounceFury splash behaviour the menu expects).
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    final data = await PlayerData.load();
    await _flushBar();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, _, _) => MenuScreen(playerData: data),
        transitionsBuilder: (_, anim, _, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
  }

  void _jumpToOffline() {
    if (_routed) return;
    _routed = true;
    _barCtrl.stop();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => OfflineScreen(
          retryTarget: (_) => BootGateway(
            vault: widget.vault,
            sensor: widget.sensor,
            tracker: widget.tracker,
            relay: widget.relay,
            push: widget.push,
          ),
        ),
      ),
    );
  }

  // ─── visuals ─────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final media = MediaQuery.of(context);
    final isLandscape = media.orientation == Orientation.landscape;
    final asset = isLandscape
        ? 'assets/Horizontal_Loading_Screen.png'
        : 'assets/Vertical_Loading_Screen.png';

    // Logo + bar live above the bottom safe-area so the gesture
    // bar / nav bar never clip the progress indicator.
    final bottomInset = media.viewPadding.bottom + 18;
    final barHorizontalInset =
        isLandscape ? size.width * 0.22 : size.width * 0.10;
    final logoMaxWidth =
        isLandscape ? size.width * 0.42 : size.width * 0.72;
    final logoMaxHeight =
        isLandscape ? size.height * 0.45 : size.height * 0.30;

    return Scaffold(
      backgroundColor: Colors.black,
      body: SizedBox(
        width: size.width,
        height: size.height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              asset,
              fit: BoxFit.cover,
              width: size.width,
              height: size.height,
            ),
            // Bounce Fury hero logo, centered.
            Align(
              alignment: isLandscape
                  ? Alignment.center
                  : const Alignment(0, -0.25),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: size.width * 0.04),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: logoMaxWidth,
                    maxHeight: logoMaxHeight,
                  ),
                  child: Image.asset(
                    'assets/images/logo.png',
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                  ),
                ),
              ),
            ),
            Positioned(
              left: barHorizontalInset,
              right: barHorizontalInset,
              bottom: bottomInset,
              child: _BootProgress(
                bar: _barCtrl,
                dots: _dotsCtrl,
                glow: _glowCtrl,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BootProgress extends StatelessWidget {
  final AnimationController bar;
  final AnimationController dots;
  final AnimationController glow;

  const _BootProgress({
    required this.bar,
    required this.dots,
    required this.glow,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // "Loading", "Loading.", "Loading..", "Loading..." — the dots
        // animate independently from the bar so they keep moving
        // even when the bar pauses near the ceiling waiting for the
        // network round-trip to come back.
        AnimatedBuilder(
          animation: Listenable.merge([dots, glow]),
          builder: (context, _) {
            final dotCount = (dots.value * 4).floor().clamp(0, 3);
            final tail = '.' * dotCount;
            final flicker = 0.78 + glow.value * 0.22;
            return Text(
              'Loading$tail',
              style: TextStyle(
                color: Colors.white.withValues(alpha: flicker),
                fontSize: 14,
                fontWeight: FontWeight.w800,
                letterSpacing: 2.6,
                shadows: const [
                  Shadow(
                    color: Color(0xCC000000),
                    blurRadius: 6,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        // Horizontal progress bar. Fills left → right driven by the
        // gateway's bar controller. Sits at ~0–92% during the actual
        // boot work; the final flush to 100% happens once, right
        // before navigation, via _flushBar() in the parent state.
        Container(
          height: 10,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: const Color(0xFFFF7733).withValues(alpha: 0.45),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.55),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: AnimatedBuilder(
            animation: Listenable.merge([bar, glow]),
            builder: (context, _) {
              final value = bar.value.clamp(0.0, 1.0);
              final pulse = 0.45 + glow.value * 0.40;
              return Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: value,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          Color(0xFFCC2200),
                          Color(0xFFFF4500),
                          Color(0xFFFFB347),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFF6600)
                              .withValues(alpha: pulse),
                          blurRadius: 12,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
