import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Discrete 10-Cell Segmented LED Array matching Stitch Cyber-Athletic HUD specs.
class PulseSegmentedLedBar extends StatelessWidget {
  final int scorePercentage; // 0 to 100
  final Color activeColor;
  final Color inactiveColor;
  final double height;
  final double gap;
  final double cellRadius;

  const PulseSegmentedLedBar({
    super.key,
    required this.scorePercentage,
    required this.activeColor,
    this.inactiveColor = AppColors.hudSurfaceHighest,
    this.height = 8.0,
    this.gap = 4.0,
    this.cellRadius = 2.0,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = scorePercentage.clamp(0, 100);
    final activeSegments = (clamped / 10).round().clamp(0, 10);

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.hasBoundedWidth ? constraints.maxWidth : 300.0;
        final cellWidth = ((totalWidth - (9 * gap)) / 10).clamp(4.0, 50.0);

        return Row(
          mainAxisSize: MainAxisSize.max,
          children: List.generate(10, (index) {
            final isLit = index < activeSegments;
            return Container(
              width: cellWidth,
              height: height,
              margin: EdgeInsets.only(right: index < 9 ? gap : 0),
              decoration: BoxDecoration(
                color: isLit ? activeColor : inactiveColor,
                borderRadius: BorderRadius.circular(cellRadius),
                boxShadow: isLit
                    ? [
                        BoxShadow(
                          color: activeColor.withValues(alpha: 0.5),
                          blurRadius: 4,
                          spreadRadius: 0,
                        ),
                      ]
                    : null,
              ),
            );
          }),
        );
      },
    );
  }
}
