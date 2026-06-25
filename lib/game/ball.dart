import 'dart:math';
import 'package:flutter/material.dart';
import 'game_constants.dart';

enum BallState { idle, moving, rageMode }

class Ball {
  Offset position;
  Offset velocity;
  BallState state;
  double fury; // 0.0 to GameConstants.maxFury
  int bounceCount;
  int skin; // 0-3
  double trailOpacity;
  List<Offset> trail;
  double radiusScale; // for power-ups (bigger ball)
  bool isExtra; // multiball clone

  Color skinBody;
  Color skinGlow;

  Ball({
    required this.position,
    this.skin = 0,
    this.skinBody = const Color(0xFF8899CC),
    this.skinGlow = const Color(0xFF3366FF),
    this.isExtra = false,
  })  : velocity = Offset.zero,
        state = BallState.idle,
        fury = 0,
        bounceCount = 0,
        trailOpacity = 1.0,
        radiusScale = 1.0,
        trail = [];

  bool get isMoving => state != BallState.idle;
  bool get isRaging => state == BallState.rageMode;
  double get furyRatio => fury / GameConstants.maxFury;
  double get radius => GameConstants.ballRadius * radiusScale;

  Color get color {
    if (isRaging) return const Color(0xFFFF4500);
    if (fury > GameConstants.maxFury * 0.6) return const Color(0xFFFF8C00);
    if (fury > GameConstants.maxFury * 0.3) {
      return Color.lerp(skinBody, const Color(0xFFFFAA33), 0.5)!;
    }
    return skinBody;
  }

  Color get glowColor {
    if (isRaging) return const Color(0xFFFF2200);
    if (fury > GameConstants.maxFury * 0.6) return const Color(0xFFFF6600);
    return skinGlow;
  }

  double get glowRadius {
    if (isRaging) return 24.0;
    return 8.0 + furyRatio * 16.0;
  }

  void launch(Offset direction, double speedMultiplier) {
    final speed = GameConstants.baseSpeed * speedMultiplier;
    velocity = direction * speed;
    state = fury >= GameConstants.maxFury ? BallState.rageMode : BallState.moving;
    trail.clear();
  }

  void update(double dt, Size bounds) {
    if (state == BallState.idle) return;

    trail.add(position);
    if (trail.length > 12) trail.removeAt(0);

    position = position + velocity * dt;

    bool bounced = false;
    if (position.dx - radius < 0) {
      position = Offset(radius, position.dy);
      velocity = Offset(-velocity.dx, velocity.dy);
      bounced = true;
    } else if (position.dx + radius > bounds.width) {
      position = Offset(bounds.width - radius, position.dy);
      velocity = Offset(-velocity.dx, velocity.dy);
      bounced = true;
    }
    if (position.dy - radius < 0) {
      position = Offset(position.dx, radius);
      velocity = Offset(velocity.dx, -velocity.dy);
      bounced = true;
    }

    if (bounced) {
      bounceCount++;
      fury = min(GameConstants.maxFury, fury + GameConstants.furyPerBounce);
      if (fury >= GameConstants.maxFury) {
        state = BallState.rageMode;
      }
    }

    // Speed up in rage mode
    if (isRaging) {
      final currentSpeed = velocity.distance;
      final targetSpeed =
          GameConstants.baseSpeed * GameConstants.rageSpeedMultiplier;
      if (currentSpeed < targetSpeed) {
        velocity = velocity / currentSpeed * targetSpeed;
      }
    }
  }

  void reset(Offset startPos) {
    position = startPos;
    velocity = Offset.zero;
    state = BallState.idle;
    fury = 0;
    bounceCount = 0;
    trail.clear();
  }

  Rect get rect => Rect.fromCircle(center: position, radius: radius);
}
