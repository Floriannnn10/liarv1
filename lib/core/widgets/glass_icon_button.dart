import 'dart:ui';
import 'package:flutter/material.dart';
import '../../app/theme.dart';

/// Round glass button for icons (emoji reactions, mic, settings, back).
class GlassIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final double size;
  final Color? iconColor;
  final double iconSize;

  const GlassIconButton({
    Key? key,
    required this.icon,
    this.onPressed,
    this.size = 48,
    this.iconColor,
    this.iconSize = 24,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size / 2),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.glassLight,
              border: Border.all(
                color: AppColors.glassBorder,
                width: 1,
              ),
              shape: BoxShape.circle,
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onPressed,
                child: Center(
                  child: Icon(
                    icon,
                    color: iconColor ?? AppColors.textPrimary,
                    size: iconSize,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
