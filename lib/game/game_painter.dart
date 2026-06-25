import 'package:flutter/material.dart';
import 'ball.dart';
import 'enemy.dart';
import 'powerup.dart';
import 'game_engine.dart';
import '../utils/app_colors.dart';

class GamePainter extends CustomPainter {
  final GameEngine engine;

  GamePainter({required this.engine}) : super(repaint: engine);

  @override
  void paint(Canvas canvas, Size size) {
    _drawAimLine(canvas, size);
    _drawBumpers(canvas);
    _drawPowerUps(canvas);
    _drawParticles(canvas);
    _drawEnemies(canvas);
    for (final ball in engine.balls) {
      _drawBall(canvas, ball);
    }
    _drawComboTexts(canvas);
  }

  void _drawAimLine(Canvas canvas, Size size) {
    if (!engine.showAimLine) return;
    final dots = engine.aimDots;
    final paint = Paint()..style = PaintingStyle.fill;

    for (int i = 0; i < dots.length; i++) {
      final opacity = 1.0 - i / dots.length;
      paint.color = AppColors.neutralLight.withValues(alpha: opacity * 0.7);
      canvas.drawCircle(dots[i], 4 - i * 0.12, paint);
    }

    if (engine.aimDirection != null && engine.balls.isNotEmpty) {
      final dir = engine.aimDirection!;
      final ballPos = engine.balls.first.position;
      final arrowStart = ballPos + dir * (engine.balls.first.radius + 8);
      final arrowEnd = arrowStart + dir * 30;
      canvas.drawLine(
        arrowStart,
        arrowEnd,
        Paint()
          ..color = AppColors.neutralLight.withValues(alpha: 0.8)
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _drawBumpers(Canvas canvas) {
    for (final b in engine.bumpers) {
      final flash = b.hitFlash.clamp(0.0, 1.0);
      // glow
      canvas.drawCircle(
        b.position,
        b.radius + 8 + flash * 10,
        Paint()
          ..color = AppColors.accent.withValues(alpha: 0.25 + flash * 0.5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
      // body
      canvas.drawCircle(
        b.position,
        b.radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              Color.lerp(AppColors.accentDark, Colors.white, flash)!,
              AppColors.accentDark,
            ],
          ).createShader(Rect.fromCircle(center: b.position, radius: b.radius)),
      );
      // ring
      canvas.drawCircle(
        b.position,
        b.radius,
        Paint()
          ..color = AppColors.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
      canvas.drawCircle(
        b.position,
        b.radius * 0.45,
        Paint()..color = AppColors.accent.withValues(alpha: 0.8),
      );
    }
  }

  void _drawPowerUps(Canvas canvas) {
    for (final pu in engine.powerUps) {
      final bobOffset = 4.0 * (pu.bob.remainder(6.28) - 3.14).abs() / 3.14;
      final pos = pu.position.translate(0, -bobOffset);
      // glow
      canvas.drawCircle(
        pos,
        pu.size,
        Paint()
          ..color = pu.glow.withValues(alpha: 0.4)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      );
      // disc
      canvas.drawCircle(
        pos,
        pu.size * 0.7,
        Paint()
          ..shader = RadialGradient(
            colors: [pu.glow, Color.lerp(pu.glow, Colors.black, 0.55)!],
          ).createShader(Rect.fromCircle(center: pos, radius: pu.size * 0.7)),
      );
      canvas.drawCircle(
        pos,
        pu.size * 0.7,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      _drawIcon(canvas, pos, pu.type);
    }
  }

  void _drawIcon(Canvas canvas, Offset pos, PowerUpType type) {
    String emoji;
    switch (type) {
      case PowerUpType.multiball:
        emoji = '🔥';
      case PowerUpType.bomb:
        emoji = '💣';
      case PowerUpType.slow:
        emoji = '⏳';
      case PowerUpType.magnet:
        emoji = '🧲';
    }
    final tp = TextPainter(
      text: TextSpan(text: emoji, style: const TextStyle(fontSize: 22)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, pos.translate(-tp.width / 2, -tp.height / 2));
  }

  void _drawParticles(Canvas canvas) {
    for (final p in engine.particles) {
      canvas.drawCircle(
        p.position,
        p.size,
        Paint()
          ..color = p.color.withValues(alpha: p.opacity)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
    }
  }

  void _drawEnemies(Canvas canvas) {
    for (final enemy in engine.enemies) {
      if (!enemy.isAlive) continue;
      _drawEnemy(canvas, enemy);
    }
  }

  void _drawEnemy(Canvas canvas, Enemy enemy) {
    final pos = enemy.position;
    final r = enemy.size / 2;

    canvas.drawOval(
      Rect.fromCenter(
          center: pos.translate(0, r + 4), width: r * 1.6, height: r * 0.5),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.5)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    canvas.drawCircle(pos, r, Paint()..color = enemy.bodyColor);

    canvas.drawCircle(
      pos,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.4),
          radius: 0.8,
          colors: [Colors.white.withValues(alpha: 0.25), Colors.transparent],
        ).createShader(Rect.fromCircle(center: pos, radius: r)),
    );

    canvas.drawCircle(
      pos,
      r,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.8)
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke,
    );

    _drawEyes(canvas, pos, r, enemy);

    if (enemy.hasShield && enemy.shieldHealth > 0) {
      canvas.drawCircle(
        pos,
        r + 6,
        Paint()
          ..color = AppColors.neutralLight.withValues(alpha: 0.15)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
      canvas.drawCircle(
        pos,
        r + 6,
        Paint()
          ..color = AppColors.neutralLight
              .withValues(alpha: 0.3 + enemy.shieldHealth * 0.4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }

    _drawHealthBar(canvas, pos, r, enemy);

    if (enemy.type == EnemyType.boss) {
      canvas.drawCircle(
        pos.translate(0, -r - 12),
        5,
        Paint()
          ..color = AppColors.accent
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      canvas.drawCircle(
          pos.translate(0, -r - 12), 4, Paint()..color = AppColors.accent);
    }
  }

  void _drawEyes(Canvas canvas, Offset pos, double r, Enemy enemy) {
    final eyeOffset = r * 0.3;
    final eyeR = r * 0.18;
    final leftEye = pos.translate(-eyeOffset, -r * 0.1);
    final rightEye = pos.translate(eyeOffset, -r * 0.1);

    final eyeWhite = Paint()..color = Colors.white;
    final eyePupil = Paint()..color = enemy.eyeColor;
    final glowPaint = Paint()
      ..color = enemy.eyeColor.withValues(alpha: 0.6)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    for (final eye in [leftEye, rightEye]) {
      canvas.drawCircle(eye, eyeR * 1.3, eyeWhite);
      canvas.drawCircle(eye, eyeR, eyePupil);
      canvas.drawCircle(eye, eyeR, glowPaint);
    }
  }

  void _drawHealthBar(Canvas canvas, Offset pos, double r, Enemy enemy) {
    if (enemy.health >= enemy.maxHealth) return;
    final barW = r * 2.2;
    const barH = 5.0;
    final barTop = pos.dy + r + 6;
    final barLeft = pos.dx - barW / 2;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(barLeft, barTop, barW, barH), const Radius.circular(3)),
      Paint()..color = Colors.black.withValues(alpha: 0.7),
    );

    final ratio = enemy.health / enemy.maxHealth;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(barLeft, barTop, barW * ratio, barH),
          const Radius.circular(3)),
      Paint()
        ..color = Color.lerp(AppColors.rage, const Color(0xFF44DD44), ratio)!,
    );
  }

  void _drawBall(Canvas canvas, Ball ball) {
    for (int i = 0; i < ball.trail.length; i++) {
      final opacity = (i / ball.trail.length) * 0.5;
      final trailSize = ball.radius * 0.6 * (i / ball.trail.length);
      canvas.drawCircle(
        ball.trail[i],
        trailSize,
        Paint()
          ..color = ball.glowColor.withValues(alpha: opacity)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }

    canvas.drawCircle(
      ball.position,
      ball.glowRadius,
      Paint()
        ..color = ball.glowColor.withValues(alpha: 0.35)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, ball.glowRadius),
    );

    canvas.drawCircle(
      ball.position,
      ball.radius,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.45),
          radius: 0.9,
          colors: [
            ball.color.withValues(alpha: 0.95),
            ball.color,
            Color.lerp(ball.color, Colors.black, 0.5)!,
          ],
        ).createShader(Rect.fromCircle(center: ball.position, radius: ball.radius)),
    );

    canvas.drawCircle(
      ball.position.translate(-ball.radius * 0.3, -ball.radius * 0.3),
      ball.radius * 0.3,
      Paint()..color = Colors.white.withValues(alpha: 0.35),
    );

    canvas.drawCircle(
      ball.position,
      ball.radius,
      Paint()
        ..color = ball.isRaging
            ? AppColors.rage
            : Colors.black.withValues(alpha: 0.5)
        ..strokeWidth = ball.isRaging ? 2.5 : 1.5
        ..style = PaintingStyle.stroke,
    );

    if (ball.isRaging) {
      _drawBallCracks(canvas, ball);
    }
  }

  void _drawBallCracks(Canvas canvas, Ball ball) {
    final crackPaint = Paint()
      ..color = AppColors.accent.withValues(alpha: 0.9)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    final r = ball.radius;
    final c = ball.position;
    final cracks = [
      [c.translate(-r * 0.1, -r * 0.5), c.translate(-r * 0.3, r * 0.2)],
      [c.translate(r * 0.2, -r * 0.3), c.translate(r * 0.5, r * 0.1)],
      [c.translate(-r * 0.4, r * 0.1), c.translate(r * 0.1, r * 0.4)],
    ];
    for (final crack in cracks) {
      canvas.drawLine(crack[0], crack[1], crackPaint);
    }
  }

  void _drawComboTexts(Canvas canvas) {
    for (final ct in engine.comboTexts) {
      final tp = TextPainter(
        text: TextSpan(
          text: ct.text,
          style: TextStyle(
            color: ct.color.withValues(alpha: ct.life.clamp(0, 1)),
            fontSize: 22 + (1 - ct.life) * 10,
            fontWeight: FontWeight.w900,
            shadows: [
              Shadow(
                  color: ct.color.withValues(alpha: 0.8 * ct.life),
                  blurRadius: 12),
              const Shadow(
                  color: Colors.black, offset: Offset(1, 1), blurRadius: 3),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas,
          ct.position.translate(-tp.width / 2, -tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(GamePainter oldDelegate) => true;
}
