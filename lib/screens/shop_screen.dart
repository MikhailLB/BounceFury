import 'package:flutter/material.dart';
import '../models/player_data.dart';
import '../models/skins.dart';
import '../utils/app_colors.dart';

class ShopScreen extends StatefulWidget {
  final PlayerData playerData;
  const ShopScreen({super.key, required this.playerData});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  String? _toast;

  void _showToast(String msg) {
    setState(() => _toast = msg);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _toast = null);
    });
  }

  void _onTapSkin(BallSkin skin) {
    final pd = widget.playerData;
    if (pd.unlockedSkins.contains(skin.id)) {
      setState(() {
        pd.ballSkin = skin.id;
        pd.save();
      });
      _showToast('${skin.name} equipped!');
    } else {
      if (pd.coins >= skin.price) {
        setState(() {
          pd.coins -= skin.price;
          pd.unlockedSkins.add(skin.id);
          pd.ballSkin = skin.id;
          pd.save();
        });
        _showToast('${skin.name} unlocked!');
      } else {
        _showToast('Not enough coins!');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/images/bg_hell.png',
              fit: BoxFit.cover, opacity: const AlwaysStoppedAnimation(0.35)),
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
                _buildSelectedPreview(),
                const SizedBox(height: 8),
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.all(20),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 0.82,
                    ),
                    itemCount: Skins.all.length,
                    itemBuilder: (ctx, i) => _buildSkinCard(Skins.all[i]),
                  ),
                ),
              ],
            ),
          ),
          if (_toast != null)
            Positioned(
              bottom: 40,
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
                        color: AppColors.rage.withValues(alpha: 0.4),
                        blurRadius: 12),
                  ],
                ),
                child: Text(
                  _toast!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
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
                color: AppColors.surface.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.surfaceLight),
              ),
              child: const Icon(Icons.arrow_back_rounded,
                  color: AppColors.text, size: 20),
            ),
          ),
          const SizedBox(width: 14),
          const Text('BALL SHOP',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 22,
                fontWeight: FontWeight.w900,
                letterSpacing: 3,
              )),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.surface.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: AppColors.accent.withValues(alpha: 0.5), width: 1.5),
            ),
            child: Row(
              children: [
                const Icon(Icons.monetization_on_rounded,
                    color: AppColors.accent, size: 18),
                const SizedBox(width: 6),
                Text('${widget.playerData.coins}',
                    style: const TextStyle(
                      color: AppColors.accent,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedPreview() {
    final skin = Skins.byId(widget.playerData.ballSkin);
    return SizedBox(
      height: 120,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 130,
            height: 130,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [skin.glow.withValues(alpha: 0.4), Colors.transparent],
              ),
            ),
          ),
          Image.asset(skin.asset, width: 110, height: 110),
        ],
      ),
    );
  }

  Widget _buildSkinCard(BallSkin skin) {
    final pd = widget.playerData;
    final unlocked = pd.unlockedSkins.contains(skin.id);
    final selected = pd.ballSkin == skin.id;

    return GestureDetector(
      onTap: () => _onTapSkin(skin),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? skin.glow : AppColors.surfaceLight,
            width: selected ? 2.5 : 1,
          ),
          boxShadow: selected
              ? [BoxShadow(color: skin.glow.withValues(alpha: 0.35), blurRadius: 16)]
              : [],
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            skin.glow.withValues(alpha: 0.3),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                    Image.asset(skin.asset, fit: BoxFit.contain),
                    if (!unlocked)
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.black.withValues(alpha: 0.45),
                        ),
                        child: const Center(
                          child: Icon(Icons.lock_rounded,
                              color: Colors.white, size: 28),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(skin.name,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  )),
              const SizedBox(height: 6),
              _buildCardButton(skin, unlocked, selected),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCardButton(BallSkin skin, bool unlocked, bool selected) {
    if (selected) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 7),
        decoration: BoxDecoration(
          color: skin.glow.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: skin.glow),
        ),
        child: Text('EQUIPPED',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: skin.glow,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            )),
      );
    }
    if (unlocked) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Text('SELECT',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            )),
      );
    }
    final canAfford = widget.playerData.coins >= skin.price;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(
        gradient: canAfford ? AppColors.buttonGradient : null,
        color: canAfford ? null : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.monetization_on_rounded,
              color: AppColors.accent, size: 14),
          const SizedBox(width: 4),
          Text('${skin.price}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              )),
        ],
      ),
    );
  }
}
