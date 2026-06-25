import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/player_data.dart';
import '../utils/app_colors.dart';
import 'menu_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _progressController;
  late AnimationController _logoController;
  late AnimationController _glowController;
  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;
  late Animation<double> _glowAnim;

  @override
  void initState() {
    super.initState();

    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );

    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _logoScale = Tween<double>(begin: 0.7, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.elasticOut),
    );
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
      ),
    );
    _glowAnim = Tween<double>(begin: 0.5, end: 1.0).animate(_glowController);

    _startLoading();
  }

  Future<void> _startLoading() async {
    await Future.delayed(const Duration(milliseconds: 300));
    _logoController.forward();
    _progressController.forward();

    await Future.delayed(const Duration(milliseconds: 3200));
    if (!mounted) return;

    // Lock to portrait for the rest of the game
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    final playerData = await PlayerData.load();
    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => MenuScreen(playerData: playerData),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 600),
      ),
    );
  }

  @override
  void dispose() {
    _progressController.dispose();
    _logoController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: OrientationBuilder(
        builder: (context, orientation) {
          final isLandscape = orientation == Orientation.landscape;
          return Stack(
            fit: StackFit.expand,
            children: [
              // Background image with blur
              Image.asset(
                isLandscape
                    ? 'assets/images/splash_landscape.png'
                    : 'assets/images/splash_portrait.png',
                fit: BoxFit.cover,
              ),

              // Dark overlay gradient
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.black.withOpacity(0.3),
                      Colors.black.withOpacity(0.1),
                      Colors.black.withOpacity(0.6),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),

              // Content
              SafeArea(
                child: isLandscape
                    ? _buildLandscapeLayout()
                    : _buildPortraitLayout(),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPortraitLayout() {
    return Column(
      children: [
        const Spacer(flex: 2),
        // Logo
        _buildLogo(maxWidth: 320),
        const Spacer(flex: 3),
        // Bottom loading
        _buildLoadingSection(),
        const SizedBox(height: 48),
      ],
    );
  }

  Widget _buildLandscapeLayout() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
      child: Row(
        children: [
          // Logo on the left half
          Expanded(
            flex: 5,
            child: Center(
              child: _buildLogo(maxWidth: 360),
            ),
          ),
          const SizedBox(width: 24),
          // Loading on the right half
          Expanded(
            flex: 4,
            child: Center(
              child: _buildLoadingSection(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogo(
      {required double maxWidth}) {
    return AnimatedBuilder(
      animation: _logoController,
      builder: (context, child) => Opacity(
        opacity: _logoOpacity.value,
        child: Transform.scale(
          scale: _logoScale.value,
          child: child,
        ),
      ),
      child: Container(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Image.asset(
          'assets/images/logo.png',
          fit: BoxFit.contain,
        ),
      ),
    );
  }

  Widget _buildLoadingSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Bouncing ball with shadow above the bar
          SizedBox(
            height: 54,
            child: AnimatedBuilder(
              animation: _progressController,
              builder: (context, _) {
                final t = _progressController.value;
                final p = (t * 4) % 1.0; // bounce phase
                final height = 1 - (2 * p - 1) * (2 * p - 1); // parabola 0..1
                final lift = 30 * height;
                return Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    // Shadow squashes as ball rises
                    Container(
                      width: 30 - 12 * height,
                      height: 7 - 3 * height,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.45 - 0.2 * height),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.only(bottom: lift + 6),
                      child: Image.asset(
                        'assets/images/ball_magma.png',
                        width: 36,
                        height: 36,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          // Loading text + percent
          AnimatedBuilder(
            animation: Listenable.merge([_glowAnim, _progressController]),
            builder: (context, _) => Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'LOADING',
                  style: TextStyle(
                    color: AppColors.text
                        .withValues(alpha: 0.6 + 0.4 * _glowAnim.value),
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 4,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${(_progressController.value * 100).round()}%',
                  style: const TextStyle(
                    color: AppColors.rageLight,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Progress bar
          Container(
            height: 8,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              color: AppColors.surface,
              border: Border.all(color: AppColors.surfaceLight, width: 1),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: AnimatedBuilder(
                animation: _progressController,
                builder: (context, _) => Stack(
                  children: [
                    FractionallySizedBox(
                      widthFactor: _progressController.value.clamp(0.0, 1.0),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.rageDark, AppColors.rage,
                              AppColors.accent],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.rage.withValues(alpha: 0.6),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Rotating tip
          AnimatedBuilder(
            animation: _progressController,
            builder: (context, _) {
              final idx = (_progressController.value * _tips.length)
                  .floor()
                  .clamp(0, _tips.length - 1);
              return Text(
                _tips[idx],
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textDim.withValues(alpha: 0.8),
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  height: 1.3,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  static const List<String> _tips = [
    'TIP: Bounce off walls to charge FURY!',
    'TIP: Enter RAGE MODE for explosive chain kills.',
    'TIP: Grab power-ups for multiball & bombs.',
    'TIP: Spend coins on upgrades and new skins.',
  ];
}
