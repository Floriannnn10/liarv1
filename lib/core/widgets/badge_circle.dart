import 'package:flutter/material.dart';
import '../../app/theme.dart';

/// Colored circular badge for achievements and icons.
class BadgeCircle extends StatelessWidget {
  final IconData icon;
  final Color backgroundColor;
  final Color? iconColor;
  final double size;
  final double iconSize;
  final BoxShadow? customShadow;

  const BadgeCircle({
    Key? key,
    required this.icon,
    required this.backgroundColor,
    this.iconColor,
    this.size = 56,
    this.iconSize = 28,
    this.customShadow,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: backgroundColor,
        boxShadow: [
          customShadow ??
              BoxShadow(
                color: backgroundColor.withOpacity(0.5),
                blurRadius: 12,
                spreadRadius: 1,
              ),
        ],
      ),
      child: Center(
        child: Icon(
          icon,
          color: iconColor ?? AppColors.textPrimary,
          size: iconSize,
        ),
      ),
    );
  }
}
