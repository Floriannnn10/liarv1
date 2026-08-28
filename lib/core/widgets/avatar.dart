import 'dart:convert';
import 'package:flutter/material.dart';
import '../../app/theme.dart';

/// Avatar widget with circular photo, optional gradient neon ring, online status, and card count.
class Avatar extends StatelessWidget {
  final String? imagePath;
  final String? initials;
  final double size;
  final bool isOnline;
  final int? cardCount;
  final bool showGradientRing;
  final Color? gradientStartColor;
  final Color? gradientEndColor;

  const Avatar({
    Key? key,
    this.imagePath,
    this.initials,
    this.size = AppSizes.avatarLarge,
    this.isOnline = false,
    this.cardCount,
    this.showGradientRing = false,
    this.gradientStartColor = AppColors.accentStart,
    this.gradientEndColor = AppColors.accentEnd,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    ImageProvider? memoryImageProvider;
    bool isCustomImage = false;

    if (initials != null && initials!.startsWith('data:image/') && initials!.contains('base64,')) {
      try {
        final base64Str = initials!.split('base64,')[1];
        final bytes = base64Decode(base64Str.trim());
        memoryImageProvider = MemoryImage(bytes);
        isCustomImage = true;
      } catch (e) {
        // ignore
      }
    }

    final hasImage = (imagePath != null && imagePath!.isNotEmpty) || isCustomImage;

    return Stack(
      alignment: Alignment.center,
      children: [
        // Gradient ring
        if (showGradientRing)
          Container(
            width: size + 4,
            height: size + 4,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [gradientStartColor!, gradientEndColor!],
              ),
              boxShadow: [
                BoxShadow(
                  color: (gradientEndColor ?? AppColors.accentEnd).withOpacity(0.6),
                  blurRadius: 16,
                  spreadRadius: 2,
                ),
              ],
            ),
          ),
        // Avatar circle
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.surface,
            border: Border.all(
              color: showGradientRing
                  ? Colors.transparent
                  : AppColors.accentHighlight.withOpacity(0.3),
              width: 2,
            ),
            image: hasImage
                ? DecorationImage(
                    image: isCustomImage
                        ? memoryImageProvider!
                        : (imagePath!.startsWith('http')
                            ? NetworkImage(imagePath!) as ImageProvider
                            : AssetImage(imagePath!) as ImageProvider),
                    fit: BoxFit.cover,
                  )
                : null,
          ),
          child: !hasImage
              ? Center(
                  child: Text(
                    initials ?? 'P',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: size * 0.42,
                    ),
                  ),
                )
              : null,
        ),
        // Online status dot
        if (isOnline)
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              width: size * 0.28,
              height: size * 0.28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.success,
                border: Border.all(
                  color: AppColors.bgPrimary,
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.success.withOpacity(0.6),
                    blurRadius: 8,
                  ),
                ],
              ),
            ),
          ),
        // Card count badge
        if (cardCount != null && cardCount! > 0)
          Positioned(
            top: -4,
            right: -4,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.dangerStart,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.dangerStart.withOpacity(0.6),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Text(
                '$cardCount',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.textPrimary,
                      fontSize: size * 0.2,
                    ),
              ),
            ),
          ),
      ],
    );
  }
}
