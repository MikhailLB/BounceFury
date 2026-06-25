import 'package:flutter/material.dart';
import '../models/player_data.dart';
import '../models/skins.dart';
import '../utils/app_colors.dart';
import '../widgets/rage_button.dart';
import 'game_screen.dart';
import 'upgrade_screen.dart';
import 'shop_screen.dart';
import 'webview_screen.dart';

class MenuScreen extends StatefulWidget {
  final PlayerData playerData;
  const MenuScreen({super.key, required this.playerData});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _startGame() {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => GameScreen(
          playerData: widget.playerData,
          levelId: widget.playerData.level,
        ),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 400),
      ),
    ).then((_) => setState(() {}));
  }

  void _openUpgrades() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => UpgradeScreen(playerData: widget.playerData),
      ),
    ).then((_) => setState(() {}));
  }

  void _openLevels() {
    _showLevelSelector();
  }

  void _openShop() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ShopScreen(playerData: widget.playerData),
      ),
    ).then((_) => setState(() {}));
  }

  void _showLevelSelector() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _LevelSelectorSheet(
        playerData: widget.playerData,
        onSelectLevel: (levelId) {
          Navigator.pop(ctx);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => GameScreen(
                playerData: widget.playerData,
                levelId: levelId,
              ),
            ),
          ).then((_) => setState(() {}));
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background
          Image.asset(
            'assets/images/bg_dungeon.png',
            fit: BoxFit.cover,
            opacity: const AlwaysStoppedAnimation(0.55),
          ),

          // Gradient overlay
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xCC0A0A0F),
                  Color(0x550A0A0F),
                  Color(0xDD0A0A0F),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 20),

                // Top bar: coins & score
                _buildTopBar(),

                const Spacer(flex: 2),

                // Logo
                AnimatedBuilder(
                  animation: _pulseAnim,
                  builder: (context, child) => Transform.scale(
                    scale: _pulseAnim.value,
                    child: child,
                  ),
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: Image.asset('assets/images/logo.png'),
                  ),
                ),

                const Spacer(flex: 1),

                // Ball preview
                _buildBallPreview(),

                const Spacer(flex: 2),

                // Buttons
                RageButton(
                  onPressed: _startGame,
                  label: 'PLAY',
                  icon: Icons.play_arrow_rounded,
                  fontSize: 22,
                ),

                const SizedBox(height: 16),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildSecondaryButton(
                          icon: Icons.map_outlined,
                          label: 'LEVELS',
                          onTap: _openLevels,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildSecondaryButton(
                          icon: Icons.upgrade_rounded,
                          label: 'UPGRADE',
                          onTap: _openUpgrades,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildSecondaryButton(
                          icon: Icons.shopping_bag_rounded,
                          label: 'SHOP',
                          onTap: _openShop,
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(flex: 1),

                // Footer links
                _buildFooter(),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Coins
          _buildStatChip(
            icon: Icons.monetization_on_rounded,
            color: AppColors.accent,
            value: '${widget.playerData.coins}',
          ),
          // High score
          _buildStatChip(
            icon: Icons.emoji_events_rounded,
            color: AppColors.rageLight,
            value: '${widget.playerData.highScore}',
          ),
        ],
      ),
    );
  }

  Widget _buildStatChip({
    required IconData icon,
    required Color color,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface.withOpacity(0.85),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.5), width: 1.5),
        boxShadow: [
          BoxShadow(color: color.withOpacity(0.2), blurRadius: 8),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 6),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBallPreview() {
    final skin = Skins.byId(widget.playerData.ballSkin);
    return SizedBox(
      height: 110,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [skin.glow.withValues(alpha: 0.45), Colors.transparent],
              ),
            ),
          ),
          Image.asset(skin.asset, width: 96, height: 96),
        ],
      ),
    );
  }

  Widget _buildSecondaryButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.surfaceLight, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: AppColors.rageLight, size: 24),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooter() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildFooterLink('Privacy Policy', () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const WebViewScreen(
                title: 'Privacy Policy',
                url: 'https://bouncefury.com/privacy-policy.html',
              ),
            ),
          );
        }),
        Container(
          width: 1,
          height: 14,
          margin: const EdgeInsets.symmetric(horizontal: 12),
          color: AppColors.textDim.withOpacity(0.4),
        ),
        _buildFooterLink('Support', () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const WebViewScreen(
                title: 'Support',
                url: 'https://bouncefury.com/support.html',
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildFooterLink(String text, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.textDim,
          fontSize: 12,
          decoration: TextDecoration.underline,
          decorationColor: AppColors.textDim,
        ),
      ),
    );
  }
}

// Level selector bottom sheet
class _LevelSelectorSheet extends StatelessWidget {
  final PlayerData playerData;
  final void Function(int levelId) onSelectLevel;

  const _LevelSelectorSheet({
    required this.playerData,
    required this.onSelectLevel,
  });

  static const zoneColors = [
    AppColors.neutralLight,
    Color(0xFFFF6600),
    Color(0xFFCC0033),
  ];

  static const zoneNames = ['Dungeon', 'Volcano', 'Hell Arena'];
  static const zoneBgs = [
    'assets/images/bg_dungeon.png',
    'assets/images/bg_volcano.png',
    'assets/images/bg_hell.png',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: const BoxDecoration(
        color: AppColors.backgroundMid,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: AppColors.surfaceLight, width: 1.5),
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'SELECT LEVEL',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              letterSpacing: 3,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: 9,
              itemBuilder: (ctx, i) {
                final levelId = i + 1;
                final zone = i ~/ 3;
                final isLocked = levelId > playerData.level;
                final isCurrentMax = levelId == playerData.level;

                return _LevelTile(
                  levelId: levelId,
                  zone: zone,
                  isLocked: isLocked,
                  isCurrent: isCurrentMax,
                  zoneColor: zoneColors[zone],
                  zoneName: zoneNames[zone],
                  bgImage: zoneBgs[zone],
                  onTap: isLocked ? null : () => onSelectLevel(levelId),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _LevelTile extends StatelessWidget {
  final int levelId;
  final int zone;
  final bool isLocked;
  final bool isCurrent;
  final Color zoneColor;
  final String zoneName;
  final String bgImage;
  final VoidCallback? onTap;

  const _LevelTile({
    required this.levelId,
    required this.zone,
    required this.isLocked,
    required this.isCurrent,
    required this.zoneColor,
    required this.zoneName,
    required this.bgImage,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        height: 70,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isCurrent ? zoneColor : AppColors.surfaceLight,
            width: isCurrent ? 2 : 1,
          ),
          boxShadow: isCurrent
              ? [BoxShadow(color: zoneColor.withOpacity(0.3), blurRadius: 10)]
              : [],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            // Background
            Positioned.fill(
              child: Image.asset(bgImage, fit: BoxFit.cover),
            ),
            Positioned.fill(
              child: Container(
                color: Colors.black.withOpacity(isLocked ? 0.75 : 0.5),
              ),
            ),
            // Content
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  // Level number
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isLocked
                          ? AppColors.surface
                          : zoneColor.withOpacity(0.25),
                      border: Border.all(
                        color: isLocked ? AppColors.surfaceLight : zoneColor,
                        width: 2,
                      ),
                    ),
                    child: Center(
                      child: isLocked
                          ? const Icon(Icons.lock, color: AppColors.textDim, size: 18)
                          : Text(
                              '$levelId',
                              style: TextStyle(
                                color: zoneColor,
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'LEVEL $levelId',
                        style: TextStyle(
                          color: isLocked ? AppColors.textDim : AppColors.text,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        zoneName,
                        style: TextStyle(
                          color: isLocked ? AppColors.textDim : zoneColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  if (isCurrent)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: zoneColor.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: zoneColor, width: 1),
                      ),
                      child: Text(
                        'CURRENT',
                        style: TextStyle(
                          color: zoneColor,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
