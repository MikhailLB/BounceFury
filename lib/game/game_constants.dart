class GameConstants {
  static const double ballRadius = 18.0;
  static const double baseSpeed = 420.0;
  static const double maxFury = 10.0;
  static const double furyPerBounce = 1.0;
  static const int rageModeThreshold = 10; // fury points to enter rage
  static const double rageSpeedMultiplier = 1.6;
  static const double baseDamage = 1.0;
  static const double rageExplosionRadius = 80.0;

  static const List<Map<String, dynamic>> levels = [
    {
      'id': 1,
      'name': 'Dungeon',
      'zone': 0,
      'enemies': 5,
      'coins': 30,
      'maxBounces': 20,
    },
    {
      'id': 2,
      'name': 'Deep Dungeon',
      'zone': 0,
      'enemies': 7,
      'coins': 45,
      'maxBounces': 25,
    },
    {
      'id': 3,
      'name': 'Dungeon Boss',
      'zone': 0,
      'enemies': 8,
      'coins': 60,
      'maxBounces': 30,
      'hasBoss': true,
    },
    {
      'id': 4,
      'name': 'Volcano Entry',
      'zone': 1,
      'enemies': 8,
      'coins': 55,
      'maxBounces': 28,
    },
    {
      'id': 5,
      'name': 'Lava Core',
      'zone': 1,
      'enemies': 10,
      'coins': 70,
      'maxBounces': 32,
    },
    {
      'id': 6,
      'name': 'Volcano Boss',
      'zone': 1,
      'enemies': 12,
      'coins': 90,
      'maxBounces': 35,
      'hasBoss': true,
    },
    {
      'id': 7,
      'name': 'Hell Arena',
      'zone': 2,
      'enemies': 12,
      'coins': 80,
      'maxBounces': 38,
    },
    {
      'id': 8,
      'name': 'Demon Pit',
      'zone': 2,
      'enemies': 14,
      'coins': 95,
      'maxBounces': 40,
    },
    {
      'id': 9,
      'name': 'Hell Boss',
      'zone': 2,
      'enemies': 15,
      'coins': 120,
      'maxBounces': 45,
      'hasBoss': true,
    },
  ];

  static const List<String> zoneNames = ['Dungeon', 'Volcano', 'Hell Arena'];
  static const List<String> enemyTypes = [
    'grunt',
    'brute',
    'shielder',
    'bomber',
    'boss'
  ];
}
