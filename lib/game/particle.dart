import 'dart:math';
import 'package:flutter/material.dart';

class Particle {
  Offset position;
  Offset velocity;
  Color color;
  double life; // 0 to 1
  double maxLife;
  double size;
  bool isDead;

  Particle({
    required this.position,
    required this.velocity,
    required this.color,
    required this.maxLife,
    required this.size,
  })  : life = maxLife,
        isDead = false;

  void update(double dt) {
    life -= dt;
    if (life <= 0) {
      isDead = true;
      return;
    }
    velocity = velocity * 0.96;
    position = position + velocity * dt;
  }

  double get opacity => (life / maxLife).clamp(0, 1);

  static List<Particle> explosion(Offset center, Color color, int count) {
    final rng = Random();
    return List.generate(count, (_) {
      final angle = rng.nextDouble() * pi * 2;
      final speed = 80 + rng.nextDouble() * 280;
      return Particle(
        position: center,
        velocity: Offset(cos(angle) * speed, sin(angle) * speed),
        color: color,
        maxLife: 0.3 + rng.nextDouble() * 0.5,
        size: 3 + rng.nextDouble() * 7,
      );
    });
  }

  static List<Particle> trail(Offset center, Color color) {
    final rng = Random();
    return List.generate(3, (_) {
      final angle = rng.nextDouble() * pi * 2;
      final speed = 20 + rng.nextDouble() * 60;
      return Particle(
        position: center +
            Offset(
              (rng.nextDouble() - 0.5) * 10,
              (rng.nextDouble() - 0.5) * 10,
            ),
        velocity: Offset(cos(angle) * speed, sin(angle) * speed),
        color: color,
        maxLife: 0.15 + rng.nextDouble() * 0.2,
        size: 2 + rng.nextDouble() * 4,
      );
    });
  }
}
