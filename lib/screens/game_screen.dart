import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../game/game_engine.dart';
import '../game/game_painter.dart';
import '../models/player_data.dart';
import '../utils/app_colors.dart';
import '../widgets/fury_meter.dart';

class GameScreen extends StatefulWidget {
  final PlayerData playerData;
  final int levelId;

  const GameScreen({
    super.key,
    required this.playerData,
    required this.levelId,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  late GameEngine _engine;
  late Ticker _ticker;
  Duration _lastTime = Duration.zero;
  double _topInset = 60;

  static const List<String> _zoneBgs = [
    'assets/images/bg_dungeon.png',
    'assets/images/bg_volcano.png',
    'assets/images/bg_hell.png',
  ];

  @override
  void initState() {
    super.initState();
    _engine = GameEngine(widget.playerData);
    _ticker = createTicker(_onTick)..start();
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTime == Duration.zero
        ? 0.016
        : (elapsed - _lastTime).inMicroseconds / 1000000.0;
    _lastTime = elapsed;
    _engine.update(dt.clamp(0, 0.05));
  }

  @override
  void dispose() {
    _ticker.dispose();
    _engine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Keep enemy spawn area below the top HUD (status bar + top bar).
    _topInset = MediaQuery.of(context).padding.top + 72;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;

          if (_engine.gameSize == Size.zero ||
              _engine.gameSize != size) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _engine.init(size, widget.levelId, topInset: _topInset);
            });
          }

          return Stack(
            children: [
              // Background
              Positioned.fill(
                child: Image.asset(
                  _zoneBgs[(_engine.zone).clamp(0, 2)],
                  fit: BoxFit.cover,
                ),
              ),
              Positioned.fill(
                child: Container(color: Colors.black.withOpacity(0.35)),
              ),

              // Game canvas
              Positioned.fill(
                child: GestureDetector(
                  onPanStart: (d) => _engine.onAimStart(d.localPosition),
                  onPanUpdate: (d) => _engine.onAimUpdate(d.localPosition),
                  onPanEnd: (d) => _engine.onAimEnd(d.localPosition),
                  child: ListenableBuilder(
                    listenable: _engine,
                    builder: (context, _) => CustomPaint(
                      painter: GamePainter(engine: _engine),
                      size: size,
                    ),
                  ),
                ),
              ),

              // HUD
              SafeArea(
                child: ListenableBuilder(
                  listenable: _engine,
                  builder: (context, _) => _buildHUD(size),
                ),
              ),

              // Overlays
              ListenableBuilder(
                listenable: _engine,
                builder: (context, _) {
                  if (_engine.status == GameStatus.levelComplete) {
                    return _buildLevelCompleteOverlay();
                  }
                  if (_engine.status == GameStatus.gameOver) {
                    return _buildGameOverOverlay();
                  }
                  if (_engine.status == GameStatus.paused) {
                    return _buildPauseOverlay();
                  }
                  return const SizedBox.shrink();
                },
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHUD(Size size) {
    return Stack(
      children: [
        // Top bar
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: _buildTopBar(),
        ),

        // Fury meter left
        Positioned(
          left: 8,
          top: size.height * 0.2,
          child: FuryMeter(
            fury: _engine.ball.furyRatio,
            isRageMode: _engine.ball.isRaging,
          ),
        ),

        // Throws left (right side)
        Positioned(
          right: 8,
          top: size.height * 0.2,
          child: _buildThrowsCounter(),
        ),

        // Rage mode banner
        if (_engine.ball.isRaging)
          Positioned(
            top: size.height * 0.08,
            left: 0,
            right: 0,
            child: _buildRageBanner(),
          ),

        // Active power-up effects
        if (_engine.slowActive || _engine.magnetActive || _engine.balls.length > 1)
          Positioned(
            top: 70,
            left: 0,
            right: 0,
            child: Center(child: _buildEffectsRow()),
          ),

        // Bottom: aim hint
        if (_engine.status == GameStatus.aiming)
          Positioned(
            bottom: 20,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.surface.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'SWIPE UP TO LAUNCH',
                  style: TextStyle(
                    color: AppColors.textDim,
                    fontSize: 12,
                    letterSpacing: 2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildTopBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.black.withOpacity(0.7), Colors.transparent],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Row(
        children: [
          // Pause button
          GestureDetector(
            onTap: () => setState(() {
              _engine.status = _engine.status == GameStatus.paused
                  ? GameStatus.aiming
                  : GameStatus.paused;
            }),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.surface.withOpacity(0.8),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.surfaceLight),
              ),
              child: Icon(
                _engine.status == GameStatus.paused
                    ? Icons.play_arrow_rounded
                    : Icons.pause_rounded,
                color: AppColors.text,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Level & zone
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'LEVEL ${widget.levelId}',
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                ['DUNGEON', 'VOLCANO', 'HELL ARENA'][_engine.zone],
                style: TextStyle(
                  color: [
                    AppColors.neutralLight,
                    const Color(0xFFFF6600),
                    const Color(0xFFCC0033),
                  ][_engine.zone],
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),

          // Goal: enemies left
          Expanded(
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.surface.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: AppColors.rage.withValues(alpha: 0.6),
                      width: 1.2),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.gps_fixed_rounded,
                        color: AppColors.rageLight, size: 14),
                    const SizedBox(width: 5),
                    Text(
                      '${_engine.enemiesLeft}/${_engine.enemiesTotal}',
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Score
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${_engine.score}',
                style: const TextStyle(
                  color: AppColors.accent,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Row(
                children: [
                  const Icon(Icons.monetization_on_rounded,
                      color: AppColors.accent, size: 12),
                  const SizedBox(width: 4),
                  Text(
                    '+${_engine.coinsEarned}',
                    style: const TextStyle(
                      color: AppColors.accent,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildThrowsCounter() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface.withOpacity(0.85),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.surfaceLight, width: 1),
      ),
      child: Column(
        children: [
          const Icon(Icons.sports_baseball, color: AppColors.textDim, size: 16),
          const SizedBox(height: 4),
          Text(
            '${_engine.throwsLeft}',
            style: TextStyle(
              color: _engine.throwsLeft <= 3
                  ? AppColors.rage
                  : AppColors.text,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          const Text(
            'LEFT',
            style: TextStyle(
              color: AppColors.textDim,
              fontSize: 8,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEffectsRow() {
    final chips = <Widget>[];
    if (_engine.balls.length > 1) {
      chips.add(_effectChip('🔥', 'x${_engine.balls.length}',
          const Color(0xFFFF6600)));
    }
    if (_engine.slowActive) {
      chips.add(_effectChip('⏳', '${_engine.slowTimer.ceil()}s',
          const Color(0xFF33AAFF)));
    }
    if (_engine.magnetActive) {
      chips.add(_effectChip('🧲', '${_engine.magnetTimer.ceil()}s',
          const Color(0xFFFFCC00)));
    }
    return Wrap(
      spacing: 8,
      children: chips,
    );
  }

  Widget _effectChip(String emoji, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color, width: 1.2),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 8),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 13)),
          const SizedBox(width: 4),
          Text(value,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              )),
        ],
      ),
    );
  }

  Widget _buildRageBanner() {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.rage.withOpacity(0.2),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.rage, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: AppColors.rage.withOpacity(0.4),
              blurRadius: 16,
              spreadRadius: 2,
            ),
          ],
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('🔥', style: TextStyle(fontSize: 18)),
            SizedBox(width: 8),
            Text(
              'RAGE MODE',
              style: TextStyle(
                color: AppColors.rage,
                fontSize: 16,
                fontWeight: FontWeight.w900,
                letterSpacing: 3,
              ),
            ),
            SizedBox(width: 8),
            Text('🔥', style: TextStyle(fontSize: 18)),
          ],
        ),
      ),
    );
  }

  Widget _buildLevelCompleteOverlay() {
    return _buildResultOverlay(
      isWin: true,
      title: 'LEVEL COMPLETE!',
      subtitle: 'All enemies destroyed',
      titleColor: AppColors.accent,
      onNext: () {
        widget.playerData.level =
            (widget.playerData.level + 1).clamp(1, 9);
        widget.playerData.save();
        Navigator.pop(context);
      },
      onReplay: () {
        _engine.init(_engine.gameSize, widget.levelId, topInset: _topInset);
      },
    );
  }

  Widget _buildGameOverOverlay() {
    return _buildResultOverlay(
      isWin: false,
      title: 'GAME OVER',
      subtitle: 'Out of throws — ${_engine.enemiesLeft} enemies left',
      titleColor: AppColors.rage,
      onNext: null,
      onReplay: () {
        _engine.init(_engine.gameSize, widget.levelId, topInset: _topInset);
        _lastTime = Duration.zero;
      },
    );
  }

  Widget _buildResultOverlay({
    required bool isWin,
    required String title,
    required String subtitle,
    required Color titleColor,
    required VoidCallback? onNext,
    required VoidCallback onReplay,
  }) {
    return Container(
      color: Colors.black.withOpacity(0.75),
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 32),
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: AppColors.backgroundMid,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: titleColor.withOpacity(0.6),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: titleColor.withOpacity(0.3),
                blurRadius: 30,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isWin ? '🏆' : '💀',
                style: const TextStyle(fontSize: 52),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: TextStyle(
                  color: titleColor,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                  shadows: [
                    Shadow(
                      color: titleColor.withValues(alpha: 0.6),
                      blurRadius: 16,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textDim,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 20),

              // Stats
              _buildStatRow('Score', '${_engine.score}', AppColors.accent),
              const SizedBox(height: 6),
              _buildStatRow(
                  'Best combo', 'x${_engine.maxCombo}', AppColors.rageLight),
              const SizedBox(height: 6),
              _buildStatRow(
                  'Coins earned', '+${_engine.coinsEarned}', AppColors.accent),
              const SizedBox(height: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.surface.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Coins = destroyed enemies.\nChain kills in RAGE for x2 bonus!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textDim,
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Buttons
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: onReplay,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.surfaceLight),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.replay_rounded,
                                color: AppColors.text, size: 20),
                            SizedBox(width: 6),
                            Text(
                              'RETRY',
                              style: TextStyle(
                                color: AppColors.text,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (onNext != null) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: GestureDetector(
                        onTap: onNext,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            gradient: AppColors.buttonGradient,
                            borderRadius: BorderRadius.circular(12),
                            border:
                                Border.all(color: AppColors.rageLight),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.rage.withOpacity(0.4),
                                blurRadius: 12,
                              ),
                            ],
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'NEXT',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1,
                                ),
                              ),
                              SizedBox(width: 6),
                              Icon(Icons.arrow_forward_rounded,
                                  color: Colors.white, size: 20),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(width: 12),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          vertical: 12, horizontal: 14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.surfaceLight),
                      ),
                      child: const Icon(Icons.home_rounded,
                          color: AppColors.text, size: 20),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPauseOverlay() {
    return Container(
      color: Colors.black.withOpacity(0.7),
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 48),
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: AppColors.backgroundMid,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.surfaceLight, width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'PAUSED',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 3,
                ),
              ),
              const SizedBox(height: 24),
              GestureDetector(
                onTap: () => setState(() {
                  _engine.status = GameStatus.aiming;
                }),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 32, vertical: 12),
                  decoration: BoxDecoration(
                    gradient: AppColors.buttonGradient,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.rageLight),
                  ),
                  child: const Text(
                    'RESUME',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Text(
                  'EXIT TO MENU',
                  style: TextStyle(
                    color: AppColors.textDim,
                    fontSize: 13,
                    decoration: TextDecoration.underline,
                    decorationColor: AppColors.textDim,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatRow(String label, String value, Color valueColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.textDim, fontSize: 14),
        ),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}
