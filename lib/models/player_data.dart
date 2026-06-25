import 'package:shared_preferences/shared_preferences.dart';

class PlayerData {
  int coins;
  int level;
  int highScore;
  int ballSpeed; // upgrade level 1-5
  int ballDamage; // upgrade level 1-5
  int explosionRadius; // upgrade level 1-5
  int startFury; // upgrade level 1-5
  int ballSkin; // selected skin id
  Set<int> unlockedSkins;

  PlayerData({
    this.coins = 0,
    this.level = 1,
    this.highScore = 0,
    this.ballSpeed = 1,
    this.ballDamage = 1,
    this.explosionRadius = 1,
    this.startFury = 1,
    this.ballSkin = 0,
    Set<int>? unlockedSkins,
  }) : unlockedSkins = unlockedSkins ?? {0};

  static Future<PlayerData> load() async {
    final prefs = await SharedPreferences.getInstance();
    final unlocked = (prefs.getStringList('unlockedSkins') ?? ['0'])
        .map(int.parse)
        .toSet();
    return PlayerData(
      coins: prefs.getInt('coins') ?? 0,
      level: prefs.getInt('level') ?? 1,
      highScore: prefs.getInt('highScore') ?? 0,
      ballSpeed: prefs.getInt('ballSpeed') ?? 1,
      ballDamage: prefs.getInt('ballDamage') ?? 1,
      explosionRadius: prefs.getInt('explosionRadius') ?? 1,
      startFury: prefs.getInt('startFury') ?? 1,
      ballSkin: prefs.getInt('ballSkin') ?? 0,
      unlockedSkins: unlocked,
    );
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('coins', coins);
    await prefs.setInt('level', level);
    await prefs.setInt('highScore', highScore);
    await prefs.setInt('ballSpeed', ballSpeed);
    await prefs.setInt('ballDamage', ballDamage);
    await prefs.setInt('explosionRadius', explosionRadius);
    await prefs.setInt('startFury', startFury);
    await prefs.setInt('ballSkin', ballSkin);
    await prefs.setStringList(
        'unlockedSkins', unlockedSkins.map((e) => e.toString()).toList());
  }

  int get upgradeCost => 100;

  double get speedMultiplier => 1.0 + (ballSpeed - 1) * 0.2;
  double get damageMultiplier => 1.0 + (ballDamage - 1) * 0.25;
  double get explosionMultiplier => 1.0 + (explosionRadius - 1) * 0.3;
  double get startFuryAmount => (startFury - 1) * 0.1;
}
