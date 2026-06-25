import 'package:flutter/material.dart';

class BallSkin {
  final int id;
  final String name;
  final String asset;
  final int price;
  final Color body;
  final Color glow;
  final Color accent;

  const BallSkin({
    required this.id,
    required this.name,
    required this.asset,
    required this.price,
    required this.body,
    required this.glow,
    required this.accent,
  });
}

class Skins {
  static const List<BallSkin> all = [
    BallSkin(
      id: 0,
      name: 'Energy',
      asset: 'assets/images/ball_blue.png',
      price: 0,
      body: Color(0xFFB0C4DE),
      glow: Color(0xFF3366FF),
      accent: Color(0xFF66CCFF),
    ),
    BallSkin(
      id: 1,
      name: 'Magma',
      asset: 'assets/images/ball_magma.png',
      price: 250,
      body: Color(0xFFFF5522),
      glow: Color(0xFFFF3300),
      accent: Color(0xFFFFCC00),
    ),
    BallSkin(
      id: 2,
      name: 'Toxic',
      asset: 'assets/images/ball_toxic.png',
      price: 500,
      body: Color(0xFF55DD22),
      glow: Color(0xFF66FF00),
      accent: Color(0xFFCC44FF),
    ),
    BallSkin(
      id: 3,
      name: 'Golden',
      asset: 'assets/images/ball_gold.png',
      price: 1000,
      body: Color(0xFFFFD700),
      glow: Color(0xFFFFAA00),
      accent: Color(0xFFFFF0AA),
    ),
  ];

  static BallSkin byId(int id) =>
      all.firstWhere((s) => s.id == id, orElse: () => all.first);
}
