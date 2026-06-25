import 'package:flutter/material.dart';

import '../env/app_facade.dart';
import '../portal/net_sensor.dart';
import '../portal/push_bridge.dart';
import '../portal/vault.dart';
import 'portal_stage.dart';

/// Lightweight push-permission prompt shown once between the boot
/// gateway and the portal stage. Backed by the project-specific
/// `Vertical_Notifications_Screen.webp` / horizontal asset.
///
/// Buttons:
///   • [Accept] — fires the OS dialog via [PushBridge.requestPermission].
///   • [Skip]   — re-arms the cooldown and routes straight to the portal.
class PushPromptScreen extends StatelessWidget {
  final Vault vault;
  final PushBridge push;
  final NetSensor sensor;
  final String portalUrl;

  const PushPromptScreen({
    super.key,
    required this.vault,
    required this.push,
    required this.sensor,
    required this.portalUrl,
  });

  Future<void> _accept(BuildContext context) async {
    await push.requestPermission();
    if (!vault.pushGranted) {
      await _armCooldown();
    }
    if (context.mounted) _continue(context);
  }

  Future<void> _skip(BuildContext context) async {
    await _armCooldown();
    if (context.mounted) _continue(context);
  }

  Future<void> _armCooldown() async {
    final until = DateTime.now().millisecondsSinceEpoch ~/ 1000 +
        AppFacade.pushPromptCooldownSeconds;
    await vault.setPromptCooldownUntil(until);
  }

  void _continue(BuildContext context) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => PortalStage(
          initialUrl: portalUrl,
          vault: vault,
          push: push,
          sensor: sensor,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    final asset = isLandscape
        ? 'assets/Notifications/Horizontal_Notifications_Screen.webp'
        : 'assets/Notifications/Vertical_Notifications_Screen.webp';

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
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: size.height * (isLandscape ? 0.38 : 0.30),
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00000000), Color(0xD0000000)],
                  ),
                ),
              ),
            ),
            if (isLandscape)
              _LandscapeButtons(
                onAccept: () => _accept(context),
                onSkip: () => _skip(context),
              )
            else
              _PortraitButtons(
                onAccept: () => _accept(context),
                onSkip: () => _skip(context),
              ),
          ],
        ),
      ),
    );
  }
}

class _PortraitButtons extends StatelessWidget {
  final VoidCallback onAccept;
  final VoidCallback onSkip;

  const _PortraitButtons({required this.onAccept, required this.onSkip});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Positioned(
      left: size.width * 0.08,
      right: size.width * 0.08,
      bottom: size.height * 0.08,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _AcceptBlade(onTap: onAccept),
          const SizedBox(height: 14),
          _SkipChip(onTap: onSkip),
        ],
      ),
    );
  }
}

class _LandscapeButtons extends StatelessWidget {
  final VoidCallback onAccept;
  final VoidCallback onSkip;

  const _LandscapeButtons({required this.onAccept, required this.onSkip});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Positioned(
      left: 0,
      right: 0,
      bottom: size.height * 0.07,
      child: Center(
        child: SizedBox(
          width: size.width * 0.42,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _AcceptBlade(onTap: onAccept, compact: true),
              const SizedBox(height: 10),
              _SkipChip(onTap: onSkip, compact: true),
            ],
          ),
        ),
      ),
    );
  }
}

/// Wide flame-edged "Accept" button — the visual hero of the
/// notifications screen. Distinct from any other gray-flow app
/// in the catalogue: angled left edge, a flame-coloured ramp, and
/// a steady glow halo.
class _AcceptBlade extends StatefulWidget {
  final VoidCallback onTap;
  final bool compact;

  const _AcceptBlade({required this.onTap, this.compact = false});

  @override
  State<_AcceptBlade> createState() => _AcceptBladeState();
}

class _AcceptBladeState extends State<_AcceptBlade>
    with SingleTickerProviderStateMixin {
  bool _down = false;
  late final AnimationController _glow;

  @override
  void initState() {
    super.initState();
    _glow = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _glow,
      builder: (context, _) {
        final alpha = 0.35 + _glow.value * 0.5;
        return GestureDetector(
          onTapDown: (_) => setState(() => _down = true),
          onTapCancel: () => setState(() => _down = false),
          onTapUp: (_) {
            setState(() => _down = false);
            widget.onTap();
          },
          child: AnimatedScale(
            scale: _down ? 0.97 : 1.0,
            duration: const Duration(milliseconds: 90),
            child: ClipPath(
              clipper: _BladeClipper(),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(
                  vertical: widget.compact ? 14 : 18,
                  horizontal: 8,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: _down
                        ? const [
                            Color(0xFFCC2200),
                            Color(0xFFA31600),
                          ]
                        : const [
                            Color(0xFFFF6633),
                            Color(0xFFFF3300),
                            Color(0xFFCC2200),
                          ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFF6600).withValues(alpha: alpha),
                      blurRadius: 22,
                      spreadRadius: 1,
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.4),
                      blurRadius: 6,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.notifications_active_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Accept',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: widget.compact ? 17 : 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2.4,
                        shadows: const [
                          Shadow(
                            color: Color(0xAA000000),
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Subtle "Skip" pill. White text on translucent slate with a
/// thin ember border — visually subordinate to Accept.
class _SkipChip extends StatefulWidget {
  final VoidCallback onTap;
  final bool compact;

  const _SkipChip({required this.onTap, this.compact = false});

  @override
  State<_SkipChip> createState() => _SkipChipState();
}

class _SkipChipState extends State<_SkipChip> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) {
        setState(() => _down = false);
        widget.onTap();
      },
      child: AnimatedOpacity(
        opacity: _down ? 0.55 : 1.0,
        duration: const Duration(milliseconds: 80),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: widget.compact ? 22 : 28,
            vertical: widget.compact ? 8 : 10,
          ),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: const Color(0xFFFF7733).withValues(alpha: 0.55),
              width: 1.2,
            ),
          ),
          child: Text(
            'Skip',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.88),
              fontSize: widget.compact ? 13 : 15,
              fontWeight: FontWeight.w700,
              letterSpacing: 2.5,
            ),
          ),
        ),
      ),
    );
  }
}

/// Cuts the left edge of the Accept slab into an angled blade.
class _BladeClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    const slant = 22.0;
    final path = Path()
      ..moveTo(slant, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
