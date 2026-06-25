import 'dart:math';
import 'package:flutter/material.dart';
import '../utils/app_colors.dart';

enum EnemyType { grunt, brute, shielder, bomber, boss }

class Enemy {
  Offset position;
  final EnemyType type;
  double maxHealth;
  double health;
  bool isAlive;
  bool hasShield;
  double shieldHealth;
  double size;
  bool isExploding;
  double explodeTimer;
  int bounceCount;

  // Movement
  bool moves;
  double moveSpeed;
  double moveDir;
  double minX;
  double maxX;
  final Offset spawnPos;

  Enemy({
    required this.position,
    required this.type,
    required this.maxHealth,
    this.hasShield = false,
    this.shieldHealth = 1.0,
    this.moves = false,
    this.moveSpeed = 0,
  })  : health = maxHealth,
        isAlive = true,
        isExploding = false,
        explodeTimer = 0,
        bounceCount = 0,
        moveDir = 1,
        minX = 0,
        maxX = 0,
        spawnPos = position,
        size = _sizeForType(type);

  void updateMovement(double dt, double boundsWidth) {
    if (!moves || !isAlive) return;
    position = position.translate(moveSpeed * moveDir * dt, 0);
    final half = size / 2;
    if (position.dx - half < minX && moveDir < 0) moveDir = 1;
    if (position.dx + half > maxX && moveDir > 0) moveDir = -1;
  }

  static double _sizeForType(EnemyType type) {
    switch (type) {
      case EnemyType.grunt:
        return 36;
      case EnemyType.brute:
        return 52;
      case EnemyType.shielder:
        return 40;
      case EnemyType.bomber:
        return 38;
      case EnemyType.boss:
        return 72;
    }
  }

  static double healthForType(EnemyType type) {
    switch (type) {
      case EnemyType.grunt:
        return 1;
      case EnemyType.brute:
        return 3;
      case EnemyType.shielder:
        return 2;
      case EnemyType.bomber:
        return 1;
      case EnemyType.boss:
        return 8;
    }
  }

  Color get bodyColor {
    switch (type) {
      case EnemyType.grunt:
        return const Color(0xFF44AA33);
      case EnemyType.brute:
        return const Color(0xFF886633);
      case EnemyType.shielder:
        return const Color(0xFF3366BB);
      case EnemyType.bomber:
        return const Color(0xFF222222);
      case EnemyType.boss:
        return const Color(0xFF880022);
    }
  }

  Color get eyeColor {
    switch (type) {
      case EnemyType.grunt:
        return AppColors.rage;
      case EnemyType.brute:
        return AppColors.explosion;
      case EnemyType.shielder:
        return AppColors.neutralLight;
      case EnemyType.bomber:
        return AppColors.rage;
      case EnemyType.boss:
        return const Color(0xFFFFDD00);
    }
  }

  double get hitRadius => size / 2;

  void takeDamage(double dmg) {
    if (!isAlive) return;
    if (hasShield && shieldHealth > 0) {
      shieldHealth -= dmg;
      if (shieldHealth <= 0) hasShield = false;
      return;
    }
    health -= dmg;
    if (health <= 0) {
      health = 0;
      isAlive = false;
      if (type == EnemyType.bomber) {
        isExploding = true;
        explodeTimer = 0.4;
      }
    }
  }

  int get coinsOnKill {
    switch (type) {
      case EnemyType.grunt:
        return 3;
      case EnemyType.brute:
        return 6;
      case EnemyType.shielder:
        return 5;
      case EnemyType.bomber:
        return 4;
      case EnemyType.boss:
        return 30;
    }
  }

  Rect get rect => Rect.fromCenter(
        center: position,
        width: size,
        height: size,
      );

  static Enemy random(Offset position, int levelId, Random rng) {
    EnemyType type;
    if (levelId % 3 == 0 && rng.nextDouble() < 0.15) {
      type = EnemyType.boss;
    } else {
      final roll = rng.nextDouble();
      if (roll < 0.35) {
        type = EnemyType.grunt;
      } else if (roll < 0.55) {
        type = EnemyType.brute;
      } else if (roll < 0.70) {
        type = EnemyType.shielder;
      } else {
        type = EnemyType.bomber;
      }
    }
    return Enemy(
      position: position,
      type: type,
      maxHealth: healthForType(type),
      hasShield: type == EnemyType.shielder,
      shieldHealth: 1.0,
    );
  }
}
