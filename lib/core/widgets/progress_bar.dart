import 'package:flutter/material.dart';
import '../../app/theme.dart';

/// Customizable progress bar with gradient fill and glow effect.
class ProgressBar extends StatelessWidget {
  final double value; // 0.0 to 1.0
  final double height;
  final Color? trackColor;
  final Color? fillColorStart;
  final Color? fillColorEnd;
  final double? borderRadius;
  final bool showGlow;
  final Widget? label;

  const ProgressBar({
    Key? key,
    required this.value,
    this.height = 8,
    this.trackColor,
    this.fillColorStart,
    this.fillColorEnd,
    this.borderRadius,
    this.showGlow = true,
    this.label,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final track = trackColor ?? AppColors.progressTrack;
    final startColor = fillColorStart ?? AppColors.accentStart;
    final endColor = fillColorEnd ?? AppColors.accentEnd;
    final radius = borderRadius ?? (height / 2);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          label!,
          const SizedBox(height: 8),
        ],
        Stack(
          children: [
            // Track
            Container(
              height: height,
              decoration: BoxDecoration(
                color: track,
                borderRadius: BorderRadius.circular(radius),
              ),
            ),
            // Fill with gradient
            ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: Container(
                height: height,
                width: (MediaQuery.of(context).size.width - 32) * value,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [startColor, endColor],
                  ),
                  boxShadow: showGlow
                      ? [
                          BoxShadow(
                            color: endColor.withOpacity(0.5),
                            blurRadius: 12,
                          ),
                        ]
                      : [],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
