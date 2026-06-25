import 'package:flutter/material.dart';

/// Shown whenever the gray-flow side detects we're offline.
///
/// Background is the project-specific `Vertical_Nowifi_Screen.webp`
/// / `Horizontal_Nowifi_Screen.webp` asset; a single Retry button
/// sits flush at the bottom and rebuilds whichever screen called us.
class OfflineScreen extends StatefulWidget {
  final WidgetBuilder retryTarget;

  const OfflineScreen({super.key, required this.retryTarget});

  @override
  State<OfflineScreen> createState() => _OfflineScreenState();
}

class _OfflineScreenState extends State<OfflineScreen>
    with SingleTickerProviderStateMixin {
  bool _busy = false;
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _retry() async {
    if (_busy) return;
    setState(() => _busy = true);
    await Future.delayed(const Duration(milliseconds: 650));
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: widget.retryTarget),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    final asset = isLandscape
        ? 'assets/Nowifi/Horizontal_Nowifi_Screen.webp'
        : 'assets/Nowifi/Vertical_Nowifi_Screen.webp';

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
            // Subtle bottom vignette so the retry button stays readable
            // regardless of the background palette of the asset.
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: size.height * (isLandscape ? 0.32 : 0.28),
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00000000), Color(0xCC000000)],
                  ),
                ),
              ),
            ),
            Positioned(
              left: isLandscape ? size.width * 0.30 : size.width * 0.10,
              right: isLandscape ? size.width * 0.30 : size.width * 0.10,
              bottom: size.height * (isLandscape ? 0.08 : 0.09),
              child: _RetryHexButton(
                pulse: _pulseCtrl,
                busy: _busy,
                onTap: _retry,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Custom button shape: hex-cornered slab with a flame-red→ember
/// gradient. Visually distinct from the gold pill used elsewhere
/// in the developer's catalogue.
class _RetryHexButton extends StatefulWidget {
  final AnimationController pulse;
  final bool busy;
  final VoidCallback onTap;

  const _RetryHexButton({
    required this.pulse,
    required this.busy,
    required this.onTap,
  });

  @override
  State<_RetryHexButton> createState() => _RetryHexButtonState();
}

class _RetryHexButtonState extends State<_RetryHexButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.pulse,
      builder: (context, _) {
        final glow = 0.45 + widget.pulse.value * 0.45;
        return GestureDetector(
          onTapDown: (_) => setState(() => _down = true),
          onTapCancel: () => setState(() => _down = false),
          onTapUp: (_) {
            setState(() => _down = false);
            widget.onTap();
          },
          child: AnimatedScale(
            scale: _down ? 0.96 : 1.0,
            duration: const Duration(milliseconds: 110),
            child: ClipPath(
              clipper: _NotchedSlabClipper(),
              child: Container(
                height: 58,
                decoration: BoxDecoration(
                  gradient: widget.busy
                      ? const LinearGradient(
                          colors: [Color(0xFF2A1414), Color(0xFF1A0A0A)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : const LinearGradient(
                          colors: [
                            Color(0xFFFF4500),
                            Color(0xFFFF7733),
                            Color(0xFFCC2200),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFF6600)
                          .withValues(alpha: widget.busy ? 0.1 : glow * 0.55),
                      blurRadius: 22,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: widget.busy
                    ? const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Color(0xFFFFB070),
                              ),
                            ),
                          ),
                          SizedBox(width: 12),
                          Text(
                            'CONNECTING…',
                            style: TextStyle(
                              color: Color(0xFFFFB070),
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 2.4,
                            ),
                          ),
                        ],
                      )
                    : const Text(
                        'TRY AGAIN',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 3.2,
                          shadows: [
                            Shadow(
                              color: Color(0x66000000),
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Slab with the top-left and bottom-right corners chopped to give
/// the retry button a distinctive non-rectangular silhouette.
class _NotchedSlabClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    const cut = 18.0;
    final path = Path()
      ..moveTo(cut, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height - cut)
      ..lineTo(size.width - cut, size.height)
      ..lineTo(0, size.height)
      ..lineTo(0, cut)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
