import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// 5-dot discrete intensity meter matching Stitch UI.
class PulseIntensityDots extends StatelessWidget {
  final int activeDots; // 1 to 5
  final Color activeColor;
  final Color inactiveColor;
  final double dotSize;
  final double spacing;

  const PulseIntensityDots({
    super.key,
    required this.activeDots,
    this.activeColor = AppColors.hudPrimary,
    this.inactiveColor = AppColors.hudSurfaceHighest,
    this.dotSize = 10.0,
    this.spacing = 6.0,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = activeDots.clamp(0, 5);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final isLit = index < clamped;
        return Container(
          width: dotSize,
          height: dotSize,
          margin: EdgeInsets.only(right: index < 4 ? spacing : 0),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isLit ? activeColor : inactiveColor,
            boxShadow: isLit
                ? [
                    BoxShadow(
                      color: activeColor.withValues(alpha: 0.6),
                      blurRadius: 4,
                      spreadRadius: 0,
                    ),
                  ]
                : null,
          ),
        );
      }),
    );
  }
}
