import 'package:flutter/material.dart';
import '../utils/app_colors.dart';

class FuryMeter extends StatelessWidget {
  final double fury; // 0.0 to 1.0
  final bool isRageMode;

  const FuryMeter({super.key, required this.fury, this.isRageMode = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 220,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isRageMode ? AppColors.rage : AppColors.surfaceLight,
          width: 2,
        ),
        boxShadow: isRageMode
            ? [
                BoxShadow(
                  color: AppColors.rage.withOpacity(0.6),
                  blurRadius: 16,
                  spreadRadius: 2,
                )
              ]
            : [],
        color: AppColors.surface,
      ),
      padding: const EdgeInsets.all(4),
      child: Column(
        children: [
          // Label
          Text(
            'FURY',
            style: TextStyle(
              fontSize: 8,
              fontWeight: FontWeight.w900,
              color: isRageMode ? AppColors.rage : AppColors.textDim,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 4),
          // Bar
          Expanded(
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                // Background track
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    color: AppColors.backgroundMid,
                  ),
                ),
                // Fill
                AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: double.infinity,
                  height: fury * 190,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    gradient: LinearGradient(
                      colors: isRageMode
                          ? [
                              const Color(0xFFFF0000),
                              const Color(0xFFFF8C00),
                              const Color(0xFFFFFF00),
                            ]
                          : [
                              AppColors.rageDark,
                              AppColors.rage,
                              AppColors.rageLight,
                            ],
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.rage.withOpacity(0.5),
                        blurRadius: isRageMode ? 12 : 4,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
                // Tick marks
                ...List.generate(4, (i) {
                  final pos = (i + 1) * 0.25;
                  return Positioned(
                    bottom: pos * 190 - 1,
                    left: 0,
                    right: 0,
                    child: Container(
                      height: 1,
                      color: AppColors.surfaceLight.withOpacity(0.5),
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 4),
          // Flame icon at top when rage
          if (isRageMode)
            const Text('🔥', style: TextStyle(fontSize: 14))
          else
            const Icon(Icons.local_fire_department_outlined,
                size: 14, color: AppColors.textDim),
        ],
      ),
    );
  }
}
