import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../app/theme.dart';

/// Thumbnail tile for themes/tables with optional lock and checkmark indicators.
class ThemeTile extends StatelessWidget {
  final String label;
  final String? imagePath;
  final bool isSelected;
  final bool isLocked;
  final VoidCallback? onTap;
  final double size;

  const ThemeTile({
    Key? key,
    required this.label,
    this.imagePath,
    this.isSelected = false,
    this.isLocked = false,
    this.onTap,
    this.size = 120,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLocked ? null : onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              // Thumbnail
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadii.medium),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.accentEnd
                        : AppColors.accentHighlight.withOpacity(0.2),
                    width: isSelected ? 2 : 1,
                  ),
                  image: imagePath != null
                      ? DecorationImage(
                          image: AssetImage(imagePath!),
                          fit: BoxFit.cover,
                        )
                      : null,
                  color: imagePath == null ? AppColors.surface : null,
                ),
                child: imagePath == null
                    ? Center(
                        child: Icon(
                          LucideIcons.imageOff,
                          color: AppColors.textSecondary,
                          size: size * 0.4,
                        ),
                      )
                    : null,
              ),
              // Lock overlay
              if (isLocked)
                Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadii.medium),
                    color: Colors.black.withOpacity(0.6),
                  ),
                  child: Center(
                    child: Icon(
                      LucideIcons.lock,
                      color: AppColors.textPrimary,
                      size: size * 0.3,
                    ),
                  ),
                ),
              // Checkmark for selected
              if (isSelected && !isLocked)
                Positioned(
                  bottom: 8,
                  right: 8,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.accentEnd,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.accentEnd.withOpacity(0.6),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Icon(
                        LucideIcons.check,
                        color: AppColors.textPrimary,
                        size: 16,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: isLocked
                      ? AppColors.textSecondary
                      : AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
