import 'package:flutter/material.dart';

enum PowerUpType { multiball, bomb, slow, magnet }

class PowerUp {
  Offset position;
  final PowerUpType type;
  bool collected;
  double bob; // animation phase

  PowerUp({required this.position, required this.type})
      : collected = false,
        bob = 0;

  double get size => 30;
  double get hitRadius => 20;

  String get asset {
    switch (type) {
      case PowerUpType.multiball:
        return 'assets/images/pw_multiball.png';
      case PowerUpType.bomb:
        return 'assets/images/pw_bomb.png';
      case PowerUpType.slow:
        return 'assets/images/pw_slow.png';
      case PowerUpType.magnet:
        return 'assets/images/pw_magnet.png';
    }
  }

  Color get glow {
    switch (type) {
      case PowerUpType.multiball:
        return const Color(0xFFFF6600);
      case PowerUpType.bomb:
        return const Color(0xFFFF3300);
      case PowerUpType.slow:
        return const Color(0xFF33AAFF);
      case PowerUpType.magnet:
        return const Color(0xFFFFCC00);
    }
  }

  String get label {
    switch (type) {
      case PowerUpType.multiball:
        return 'MULTIBALL!';
      case PowerUpType.bomb:
        return 'BOMB!';
      case PowerUpType.slow:
        return 'SLOW TIME!';
      case PowerUpType.magnet:
        return 'COIN MAGNET!';
    }
  }
}

class Bumper {
  final Offset position;
  final double radius;
  double hitFlash; // 0..1 flash on hit

  Bumper({required this.position, this.radius = 22}) : hitFlash = 0;
}
