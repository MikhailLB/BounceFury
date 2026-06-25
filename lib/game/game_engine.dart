import 'dart:math';
import 'package:flutter/material.dart';
import 'ball.dart';
import 'enemy.dart';
import 'particle.dart';
import 'powerup.dart';
import 'game_constants.dart';
import '../models/player_data.dart';
import '../models/skins.dart';

enum GameStatus { aiming, playing, paused, levelComplete, gameOver }

class ComboText {
  final String text;
  Offset position;
  double life;
  final Color color;

  ComboText({
    required this.text,
    required this.position,
    required this.color,
  }) : life = 1.0;
}

class GameEngine extends ChangeNotifier {
  List<Ball> balls = [];
  List<Enemy> enemies = [];
  List<Particle> particles = [];
  List<ComboText> comboTexts = [];
  List<PowerUp> powerUps = [];
  List<Bumper> bumpers = [];

  GameStatus status = GameStatus.aiming;
  Size gameSize = Size.zero;

  int score = 0;
  int combo = 0;
  int maxCombo = 0;
  int coinsEarned = 0;
  int throwsLeft = 0;
  int level = 1;
  int zone = 0;

  // Power-up timers
  double slowTimer = 0;
  double magnetTimer = 0;
  double _powerUpSpawnTimer = 6;

  final PlayerData playerData;
  final _rng = Random();

  Color skinBody = const Color(0xFF8899CC);
  Color skinGlow = const Color(0xFF3366FF);

  Offset? aimStart;
  Offset? aimCurrent;
  bool showAimLine = false;

  GameEngine(this.playerData);

  Ball get aimBall => balls.isNotEmpty ? balls.first : _makeBall(Offset.zero);
  // Back-compat for HUD which referenced engine.ball
  Ball get ball => aimBall;

  bool get magnetActive => magnetTimer > 0;
  bool get slowActive => slowTimer > 0;
  int get enemiesLeft => enemies.where((e) => e.isAlive).length;
  int get enemiesTotal => enemies.length;

  Ball _makeBall(Offset pos, {bool extra = false}) {
    final b = Ball(
      position: pos,
      skin: playerData.ballSkin,
      skinBody: skinBody,
      skinGlow: skinGlow,
      isExtra: extra,
    );
    if (!extra) b.fury = GameConstants.maxFury * playerData.startFuryAmount;
    return b;
  }

  double topInset = 60;

  Offset get _startPos => Offset(gameSize.width / 2, gameSize.height - 80);

  void init(Size size, int levelId, {double topInset = 60}) {
    gameSize = size;
    level = levelId;
    this.topInset = topInset;

    final skin = Skins.byId(playerData.ballSkin);
    skinBody = skin.body;
    skinGlow = skin.glow;

    final levelData = GameConstants.levels.firstWhere((l) => l['id'] == levelId,
        orElse: () => GameConstants.levels[0]);
    zone = levelData['zone'] as int;
    throwsLeft = levelData['maxBounces'] as int;

    balls = [_makeBall(_startPos)];

    _spawnEnemies(levelData);
    _spawnBumpers();
    particles.clear();
    comboTexts.clear();
    powerUps.clear();
    score = 0;
    combo = 0;
    coinsEarned = 0;
    slowTimer = 0;
    magnetTimer = 0;
    _powerUpSpawnTimer = 5 + _rng.nextDouble() * 4;
    status = GameStatus.aiming;
    notifyListeners();
  }

  void _spawnEnemies(Map<String, dynamic> levelData) {
    enemies.clear();
    final count = levelData['enemies'] as int;
    final hasBoss = levelData['hasBoss'] == true;

    const cols = 4;
    final rows = (count / cols).ceil();
    final cellW = gameSize.width / cols;
    final startY = topInset + 40.0;
    const cellH = 70.0;

    int placed = 0;
    for (int r = 0; r < rows && placed < count; r++) {
      for (int c = 0; c < cols && placed < count; c++) {
        final x = cellW * c + cellW / 2;
        final y = startY + r * cellH;
        final pos = Offset(x, y);

        if (hasBoss && placed == 0) {
          enemies.add(Enemy(
            position: Offset(gameSize.width / 2, startY),
            type: EnemyType.boss,
            maxHealth: Enemy.healthForType(EnemyType.boss),
          ));
        } else {
          final e = Enemy.random(pos, level, _rng);
          // Enable movement for some enemies in higher zones
          if (zone >= 1 &&
              (e.type == EnemyType.grunt || e.type == EnemyType.shielder) &&
              _rng.nextDouble() < 0.45) {
            e.moves = true;
            e.moveSpeed = 40 + _rng.nextDouble() * 50 + zone * 15;
            e.moveDir = _rng.nextBool() ? 1 : -1;
            e.minX = (c * cellW) + e.size / 2;
            e.maxX = ((c + 1) * cellW) - e.size / 2;
            if (e.maxX - e.minX < e.size) {
              e.minX = e.size / 2;
              e.maxX = gameSize.width - e.size / 2;
            }
          }
          enemies.add(e);
        }
        placed++;
      }
    }
  }

  void _spawnBumpers() {
    bumpers.clear();
    if (level < 2) return;
    final midY = gameSize.height * 0.55;
    final count = 2 + (level ~/ 3);
    for (int i = 0; i < count; i++) {
      final x = gameSize.width * (0.2 + 0.6 * (i / (count - 1).clamp(1, 10)));
      final y = midY + (_rng.nextDouble() - 0.5) * gameSize.height * 0.18;
      bumpers.add(Bumper(position: Offset(x, y), radius: 20));
    }
  }

  void onAimStart(Offset pos) {
    if (status != GameStatus.aiming) return;
    aimStart = pos;
    aimCurrent = pos;
    showAimLine = true;
    notifyListeners();
  }

  void onAimUpdate(Offset pos) {
    if (status != GameStatus.aiming) return;
    aimCurrent = pos;
    notifyListeners();
  }

  void onAimEnd(Offset pos) {
    if (status != GameStatus.aiming || aimStart == null) return;
    final delta = aimStart! - pos;
    if (delta.distance < 20) {
      showAimLine = false;
      aimStart = null;
      notifyListeners();
      return;
    }
    final dir = delta / delta.distance;
    if (dir.dy >= 0) {
      showAimLine = false;
      aimStart = null;
      notifyListeners();
      return;
    }
    balls.first.launch(dir, playerData.speedMultiplier);
    throwsLeft--;
    showAimLine = false;
    aimStart = null;
    status = GameStatus.playing;
    notifyListeners();
  }

  void update(double dt) {
    if (status != GameStatus.playing) return;

    final realStep = min(dt, 0.033);

    // Timers run on real time
    if (slowTimer > 0) slowTimer -= realStep;
    if (magnetTimer > 0) magnetTimer -= realStep;

    final timeScale = slowTimer > 0 ? 0.45 : 1.0;
    final step = realStep * timeScale;

    // Bumper flash decay
    for (final b in bumpers) {
      if (b.hitFlash > 0) b.hitFlash -= realStep * 3;
    }

    // Power-up spawning
    _powerUpSpawnTimer -= realStep;
    if (_powerUpSpawnTimer <= 0 && powerUps.length < 2) {
      _spawnPowerUp();
      _powerUpSpawnTimer = 7 + _rng.nextDouble() * 6;
    }
    for (final pu in powerUps) {
      pu.bob += realStep * 3;
    }

    // Enemy movement
    for (final e in enemies) {
      e.updateMovement(step, gameSize.width);
    }

    // Update balls. Iterate over a snapshot because power-ups (multiball)
    // can append to `balls` during collision handling.
    for (final ball in List<Ball>.of(balls)) {
      if (!ball.isMoving) continue;
      ball.update(step, gameSize);

      if (ball.isRaging) {
        particles.addAll(Particle.trail(ball.position, ball.glowColor));
      }

      _checkEnemyCollisions(ball);
      _checkBumperCollisions(ball);
      _checkPowerUpCollisions(ball);
    }

    // Remove balls that fell off the bottom
    balls.removeWhere((b) =>
        b.isExtra && b.position.dy > gameSize.height + 30);

    final mainGone = balls.isEmpty ||
        (balls.every((b) => b.position.dy > gameSize.height + 30));

    // Particles (cap to avoid runaway growth with many balls)
    if (particles.length > 250) {
      particles.removeRange(0, particles.length - 250);
    }
    for (final p in particles) {
      p.update(step);
    }
    particles.removeWhere((p) => p.isDead);

    // Combo texts
    for (final ct in comboTexts) {
      ct.life -= realStep * 1.5;
      ct.position = ct.position.translate(0, -30 * realStep);
    }
    comboTexts.removeWhere((ct) => ct.life <= 0);

    // Win / lose
    final aliveEnemies = enemies.where((e) => e.isAlive).length;
    if (aliveEnemies == 0) {
      _onLevelComplete();
    } else if (mainGone) {
      _onBallLost();
    }

    notifyListeners();
  }

  void _spawnPowerUp() {
    final types = PowerUpType.values;
    final type = types[_rng.nextInt(types.length)];
    final x = gameSize.width * (0.15 + 0.7 * _rng.nextDouble());
    final y = gameSize.height * (0.3 + 0.35 * _rng.nextDouble());
    powerUps.add(PowerUp(position: Offset(x, y), type: type));
  }

  void _checkEnemyCollisions(Ball ball) {
    for (final enemy in enemies) {
      if (!enemy.isAlive) continue;
      final dist = (ball.position - enemy.position).distance;
      if (dist < ball.radius + enemy.hitRadius) {
        _handleEnemyHit(ball, enemy);
      }
    }
  }

  void _checkBumperCollisions(Ball ball) {
    for (final bumper in bumpers) {
      final diff = ball.position - bumper.position;
      final dist = diff.distance;
      if (dist < ball.radius + bumper.radius && dist > 0) {
        final normal = diff / dist;
        final dot =
            ball.velocity.dx * normal.dx + ball.velocity.dy * normal.dy;
        ball.velocity = Offset(
          ball.velocity.dx - 2 * dot * normal.dx,
          ball.velocity.dy - 2 * dot * normal.dy,
        );
        // Bumper kick
        ball.velocity = ball.velocity * 1.08;
        ball.position =
            bumper.position + normal * (ball.radius + bumper.radius + 1);
        bumper.hitFlash = 1.0;
        score += 25;
        ball.fury = min(GameConstants.maxFury, ball.fury + 0.6);
        if (ball.fury >= GameConstants.maxFury) {
          ball.state = BallState.rageMode;
        }
        particles.addAll(
            Particle.explosion(bumper.position, const Color(0xFFFFCC44), 6));
      }
    }
  }

  void _checkPowerUpCollisions(Ball ball) {
    for (final pu in powerUps) {
      if (pu.collected) continue;
      final dist = (ball.position - pu.position).distance;
      if (dist < ball.radius + pu.hitRadius) {
        pu.collected = true;
        _activatePowerUp(pu, ball);
      }
    }
    powerUps.removeWhere((pu) => pu.collected);
  }

  void _activatePowerUp(PowerUp pu, Ball ball) {
    comboTexts.add(ComboText(
      text: pu.label,
      position: pu.position,
      color: pu.glow,
    ));
    particles.addAll(Particle.explosion(pu.position, pu.glow, 18));

    switch (pu.type) {
      case PowerUpType.multiball:
        _spawnMultiball(ball);
      case PowerUpType.bomb:
        _detonateBomb(pu.position);
      case PowerUpType.slow:
        slowTimer = 4.0;
      case PowerUpType.magnet:
        magnetTimer = 7.0;
    }
  }

  static const int _maxBalls = 8;

  void _spawnMultiball(Ball source) {
    final base = source.isMoving ? source : balls.first;
    final speed = base.velocity.distance == 0
        ? GameConstants.baseSpeed * playerData.speedMultiplier
        : base.velocity.distance;
    final baseAngle = base.velocity.distance == 0
        ? -pi / 2
        : atan2(base.velocity.dy, base.velocity.dx);
    for (final da in [-0.4, 0.4]) {
      if (balls.length >= _maxBalls) break;
      final a = baseAngle + da;
      final extra = _makeBall(base.position, extra: true);
      extra.velocity = Offset(cos(a) * speed, sin(a) * speed);
      extra.state = base.isRaging ? BallState.rageMode : BallState.moving;
      extra.fury = base.fury;
      balls.add(extra);
    }
  }

  void _detonateBomb(Offset center) {
    final radius = 160.0 * playerData.explosionMultiplier;
    for (final enemy in enemies) {
      if (!enemy.isAlive) continue;
      final dist = (enemy.position - center).distance;
      if (dist < radius + enemy.hitRadius) {
        enemy.takeDamage(3);
        particles.addAll(
            Particle.explosion(enemy.position, const Color(0xFFFF6600), 12));
        if (!enemy.isAlive) {
          _awardKill(enemy, 1);
        }
      }
    }
    particles.addAll(Particle.explosion(center, const Color(0xFFFFAA00), 40));
  }

  void _handleEnemyHit(Ball ball, Enemy enemy) {
    final diff = ball.position - enemy.position;
    final normal = diff / diff.distance;

    final dot = ball.velocity.dx * normal.dx + ball.velocity.dy * normal.dy;
    ball.velocity = Offset(
      ball.velocity.dx - 2 * dot * normal.dx,
      ball.velocity.dy - 2 * dot * normal.dy,
    );

    ball.position = enemy.position + normal * (ball.radius + enemy.hitRadius + 2);

    final dmg = ball.isRaging
        ? playerData.damageMultiplier * 2.0
        : playerData.damageMultiplier;
    enemy.takeDamage(dmg);

    combo++;
    if (combo > maxCombo) maxCombo = combo;

    ball.fury = min(
      GameConstants.maxFury,
      ball.fury + GameConstants.furyPerBounce * 0.5,
    );
    if (ball.fury >= GameConstants.maxFury) {
      ball.state = BallState.rageMode;
    }

    if (!enemy.isAlive) {
      _onEnemyKilled(ball, enemy);
    } else {
      particles.addAll(Particle.explosion(
        enemy.position,
        ball.isRaging ? const Color(0xFFFF6600) : const Color(0xFFFFAA44),
        ball.isRaging ? 12 : 6,
      ));
    }
  }

  int _awardKill(Enemy enemy, int comboMul) {
    final mult = (magnetTimer > 0 ? 2 : 1) * comboMul;
    final coins = enemy.coinsOnKill * mult;
    coinsEarned += coins;
    score += 100 * combo.clamp(1, 999);
    return coins;
  }

  void _onEnemyKilled(Ball ball, Enemy enemy) {
    final coins = _awardKill(enemy, combo > 3 ? 2 : 1);

    // Floating coin reward so the player sees what they earn
    comboTexts.add(ComboText(
      text: '+$coins',
      position: enemy.position.translate(0, -enemy.size * 0.6),
      color: const Color(0xFFFFD700),
    ));

    particles.addAll(Particle.explosion(
      enemy.position,
      ball.isRaging ? const Color(0xFFFF4500) : const Color(0xFFFFAA00),
      ball.isRaging ? 30 : 15,
    ));

    if (ball.isRaging) {
      final explosionR =
          GameConstants.rageExplosionRadius * playerData.explosionMultiplier;
      for (final other in enemies) {
        if (!other.isAlive || other == enemy) continue;
        final dist = (other.position - enemy.position).distance;
        if (dist < explosionR + other.hitRadius) {
          other.takeDamage(playerData.damageMultiplier);
          particles.addAll(
              Particle.explosion(other.position, const Color(0xFFFF8C00), 8));
          if (!other.isAlive) {
            _awardKill(other, 1);
          }
        }
      }

      String comboLabel;
      Color comboColor;
      if (combo >= 8) {
        comboLabel = 'RAGE FURY!!!';
        comboColor = const Color(0xFFFF0000);
      } else if (combo >= 5) {
        comboLabel = 'FURY x$combo!';
        comboColor = const Color(0xFFFF4500);
      } else {
        comboLabel = 'x$combo!';
        comboColor = const Color(0xFFFFAA00);
      }

      comboTexts.add(ComboText(
        text: comboLabel,
        position: enemy.position,
        color: comboColor,
      ));
    }
  }

  void _onBallLost() {
    combo = 0;
    if (throwsLeft > 0) {
      balls = [_makeBall(_startPos)];
      status = GameStatus.aiming;
    } else {
      status = GameStatus.gameOver;
    }
    notifyListeners();
  }

  void _onLevelComplete() {
    if (status == GameStatus.levelComplete) return;
    status = GameStatus.levelComplete;
    playerData.coins += coinsEarned;
    if (score > playerData.highScore) playerData.highScore = score;
    playerData.save();
    notifyListeners();
  }

  Offset? get aimDirection {
    if (aimStart == null || aimCurrent == null) return null;
    final delta = aimStart! - aimCurrent!;
    if (delta.distance < 10) return null;
    return delta / delta.distance;
  }

  List<Offset> get aimDots {
    final dir = aimDirection;
    if (dir == null || dir.dy >= 0) return [];
    final dots = <Offset>[];
    var pos = balls.first.position;
    var vel = dir * 200.0;
    for (int i = 0; i < 24; i++) {
      pos = pos + vel * 0.06;
      if (pos.dx < 0 || pos.dx > gameSize.width) {
        vel = Offset(-vel.dx, vel.dy);
      }
      if (pos.dy < 0) break;
      if (i % 2 == 0) dots.add(pos);
    }
    return dots;
  }
}
