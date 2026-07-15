import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../app/theme.dart';

/// Menu button for Home screen with icon badge, title, subtitle, and gradient background.
class MenuButton extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onPressed;
  final bool isActive;
  final Color? badgeColor;
  final Color? textColor;

  const MenuButton({
    Key? key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onPressed,
    this.isActive = false,
    this.badgeColor,
    this.textColor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final badge = badgeColor ?? AppColors.accentStart;
    final text = textColor ?? AppColors.textPrimary;

    return SizedBox(
      height: 80,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadii.large),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            decoration: BoxDecoration(
              gradient: isActive
                  ? AppGradients.primaryGradient
                  : LinearGradient(
                      colors: [
                        AppColors.glassLight,
                        AppColors.glassLight.withOpacity(0.5),
                      ],
                    ),
              border: Border.all(
                color: isActive
                    ? AppColors.accentHighlight.withOpacity(0.5)
                    : AppColors.glassBorder,
                width: 1,
              ),
              borderRadius: BorderRadius.circular(AppRadii.large),
              boxShadow: isActive ? AppShadows.neonGlow : [],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onPressed,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      // Icon in colored badge
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: badge.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: badge.withOpacity(0.5),
                          ),
                        ),
                        child: Center(
                          child: Icon(
                            icon,
                            color: badge,
                            size: 24,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Title and subtitle
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    color: text,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            Text(
                              subtitle,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      // Chevron icon
                      Icon(
                        LucideIcons.chevronRight,
                        color: text.withOpacity(0.5),
                      ),
                    ],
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
