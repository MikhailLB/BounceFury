import 'package:flutter/material.dart';
import '../models/player_data.dart';
import '../models/skins.dart';
import '../utils/app_colors.dart';

class UpgradeScreen extends StatefulWidget {
  final PlayerData playerData;
  const UpgradeScreen({super.key, required this.playerData});

  @override
  State<UpgradeScreen> createState() => _UpgradeScreenState();
}

class _UpgradeScreenState extends State<UpgradeScreen> {
  bool _showNotEnough = false;

  void _upgrade(String stat) {
    final pd = widget.playerData;
    if (pd.coins < pd.upgradeCost) {
      setState(() => _showNotEnough = true);
      Future.delayed(const Duration(seconds: 2),
          () => setState(() => _showNotEnough = false));
      return;
    }
    setState(() {
      pd.coins -= pd.upgradeCost;
      switch (stat) {
        case 'speed':
          if (pd.ballSpeed < 5) pd.ballSpeed++;
        case 'damage':
          if (pd.ballDamage < 5) pd.ballDamage++;
        case 'explosion':
          if (pd.explosionRadius < 5) pd.explosionRadius++;
        case 'startFury':
          if (pd.startFury < 5) pd.startFury++;
      }
      pd.save();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/bg_dungeon.png',
            fit: BoxFit.cover,
            opacity: const AlwaysStoppedAnimation(0.4),
          ),
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xEE0A0A0F), Color(0xAA0A0A0F)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(),
                const SizedBox(height: 8),
                _buildBallShowcase(),
                const SizedBox(height: 16),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: [
                        _buildUpgradeCard(
                          stat: 'speed',
                          label: 'BALL SPEED',
                          description:
                              'Faster ball = more bounces = more fury',
                          icon: Icons.speed_rounded,
                          color: AppColors.neutralLight,
                          level: widget.playerData.ballSpeed,
                          bonus:
                              '+${((widget.playerData.speedMultiplier - 1) * 100).round()}% speed',
                        ),
                        const SizedBox(height: 12),
                        _buildUpgradeCard(
                          stat: 'damage',
                          label: 'BALL DAMAGE',
                          description:
                              'Destroy enemies faster in rage mode',
                          icon: Icons.bolt_rounded,
                          color: AppColors.rage,
                          level: widget.playerData.ballDamage,
                          bonus:
                              '+${((widget.playerData.damageMultiplier - 1) * 100).round()}% damage',
                        ),
                        const SizedBox(height: 12),
                        _buildUpgradeCard(
                          stat: 'explosion',
                          label: 'EXPLOSION RADIUS',
                          description:
                              'Bigger chain explosions in rage mode',
                          icon: Icons.local_fire_department_rounded,
                          color: AppColors.explosion,
                          level: widget.playerData.explosionRadius,
                          bonus:
                              '+${((widget.playerData.explosionMultiplier - 1) * 100).round()}% radius',
                        ),
                        const SizedBox(height: 12),
                        _buildUpgradeCard(
                          stat: 'startFury',
                          label: 'START FURY',
                          description:
                              'Begin each throw with pre-charged fury',
                          icon: Icons.whatshot_rounded,
                          color: AppColors.accent,
                          level: widget.playerData.startFury,
                          bonus:
                              '${(widget.playerData.startFuryAmount * 100).round()}% start fury',
                        ),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Not enough coins toast
          if (_showNotEnough)
            Positioned(
              bottom: 60,
              left: 32,
              right: 32,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.rage,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                        color: AppColors.rage.withOpacity(0.4), blurRadius: 12),
                  ],
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.warning_rounded, color: Colors.white),
                    SizedBox(width: 8),
                    Text(
                      'Not enough coins!',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.surface.withOpacity(0.85),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.surfaceLight),
              ),
              child: const Icon(Icons.arrow_back_rounded,
                  color: AppColors.text, size: 20),
            ),
          ),
          const SizedBox(width: 14),
          const Text(
            'UPGRADES',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 22,
              fontWeight: FontWeight.w900,
              letterSpacing: 3,
            ),
          ),
          const Spacer(),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.surface.withOpacity(0.85),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: AppColors.accent.withOpacity(0.5), width: 1.5),
              boxShadow: [
                BoxShadow(
                    color: AppColors.accent.withOpacity(0.2), blurRadius: 8),
              ],
            ),
            child: Row(
              children: [
                const Icon(Icons.monetization_on_rounded,
                    color: AppColors.accent, size: 18),
                const SizedBox(width: 6),
                Text(
                  '${widget.playerData.coins}',
                  style: const TextStyle(
                    color: AppColors.accent,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBallShowcase() {
    final skin = Skins.byId(widget.playerData.ballSkin);
    return SizedBox(
      height: 100,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  skin.glow.withValues(alpha: 0.4),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          Image.asset(skin.asset, width: 84, height: 84),
        ],
      ),
    );
  }

  Widget _buildUpgradeCard({
    required String stat,
    required String label,
    required String description,
    required IconData icon,
    required Color color,
    required int level,
    required String bonus,
  }) {
    final maxed = level >= 5;
    final cost = widget.playerData.upgradeCost;
    final canAfford = widget.playerData.coins >= cost;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface.withOpacity(0.9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: maxed ? color.withOpacity(0.8) : AppColors.surfaceLight,
          width: maxed ? 2 : 1,
        ),
        boxShadow: maxed
            ? [BoxShadow(color: color.withOpacity(0.2), blurRadius: 12)]
            : [],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Icon
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: color.withOpacity(0.4)),
              ),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(width: 14),

            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: const TextStyle(
                      color: AppColors.textDim,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 6),
                  // Stars (level indicator)
                  Row(
                    children: List.generate(5, (i) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: Icon(
                          i < level ? Icons.star_rounded : Icons.star_outline_rounded,
                          color: i < level ? color : AppColors.textDim,
                          size: 16,
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    bonus,
                    style: TextStyle(
                      color: color,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),

            // Button
            GestureDetector(
              onTap: maxed ? null : () => _upgrade(stat),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  gradient: maxed
                      ? null
                      : canAfford
                          ? AppColors.buttonGradient
                          : const LinearGradient(
                              colors: [Color(0xFF333344), Color(0xFF444466)],
                            ),
                  color: maxed ? color.withOpacity(0.2) : null,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: maxed
                        ? color
                        : canAfford
                            ? AppColors.rageLight
                            : AppColors.surfaceLight,
                  ),
                  boxShadow: (!maxed && canAfford)
                      ? [
                          BoxShadow(
                            color: AppColors.rage.withOpacity(0.4),
                            blurRadius: 8,
                          )
                        ]
                      : [],
                ),
                child: maxed
                    ? Text(
                        'MAX',
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                        ),
                      )
                    : Column(
                        children: [
                          const Icon(Icons.upgrade_rounded,
                              color: Colors.white, size: 18),
                          const SizedBox(height: 2),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.monetization_on_rounded,
                                  color: AppColors.accent, size: 10),
                              const SizedBox(width: 2),
                              Text(
                                '$cost',
                                style: TextStyle(
                                  color: canAfford
                                      ? AppColors.accent
                                      : AppColors.textDim,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
