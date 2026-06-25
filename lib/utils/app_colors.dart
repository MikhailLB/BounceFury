import 'package:flutter/material.dart';

class AppColors {
  static const Color background = Color(0xFF0A0A0F);
  static const Color backgroundMid = Color(0xFF12101A);
  static const Color rage = Color(0xFFFF4500);
  static const Color rageDark = Color(0xFFCC2200);
  static const Color rageLight = Color(0xFFFF7733);
  static const Color neutral = Color(0xFF3366FF);
  static const Color neutralLight = Color(0xFF66AAFF);
  static const Color accent = Color(0xFFFFD700);
  static const Color accentDark = Color(0xFFCC9900);
  static const Color text = Color(0xFFFFFFFF);
  static const Color textDim = Color(0xFFAAAAAA);
  static const Color enemyGreen = Color(0xFF22CC44);
  static const Color enemyPurple = Color(0xFFAA22CC);
  static const Color surface = Color(0xFF1A1830);
  static const Color surfaceLight = Color(0xFF2A2845);
  static const Color furyGlow = Color(0xFFFF6600);
  static const Color explosion = Color(0xFFFFAA00);

  static const LinearGradient rageGradient = LinearGradient(
    colors: [Color(0xFFFF4500), Color(0xFFFF8C00), Color(0xFFFFD700)],
    begin: Alignment.bottomCenter,
    end: Alignment.topCenter,
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    colors: [Color(0xFF0A0A0F), Color(0xFF1A0A2E), Color(0xFF0A0A0F)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient buttonGradient = LinearGradient(
    colors: [Color(0xFFCC2200), Color(0xFFFF4500)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
