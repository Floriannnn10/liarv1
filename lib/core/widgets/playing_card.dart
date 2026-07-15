import 'package:flutter/material.dart';
import '../../app/theme.dart';
import '../../models/game_models.dart';

// CardSuit and CardRank are defined in models/game_models.dart

/// Realistic playing card widget with rank, suit, and optional dark neon variants.
class PlayingCard extends StatelessWidget {
  final CardRank rank;
  final CardSuit suit;
  final bool isSelected;
  final bool isDarkVariant;
  final VoidCallback? onTap;
  final double width;
  final double height;
  final double cornerRadius;

  const PlayingCard({
    Key? key,
    required this.rank,
    required this.suit,
    this.isSelected = false,
    this.isDarkVariant = false,
    this.onTap,
    this.width = 80,
    this.height = 120,
    this.cornerRadius = 10,
  }) : super(key: key);

  String get rankString => rank.display;

  String get suitSymbol => suit.symbol;

  Color get suitColor => suit.isRed ? AppColors.cardInkRed : AppColors.cardInkBlack;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: width,
        height: height,
        transform: isSelected
            ? Matrix4.translationValues(0, -8, 0)
            : Matrix4.identity(),
        decoration: BoxDecoration(
          color: isDarkVariant ? AppColors.surface : AppColors.cardFace,
          borderRadius: BorderRadius.circular(cornerRadius),
          boxShadow: [
            if (isSelected)
              BoxShadow(
                color: AppColors.accentEnd.withOpacity(0.6),
                blurRadius: 16,
                spreadRadius: 2,
              )
            else
              const BoxShadow(
                color: Color.fromARGB(25, 0, 0, 0),
                blurRadius: 8,
                offset: Offset(0, 4),
              ),
          ],
        ),
        child: Stack(
          children: [
            // Glossy highlight on realistic cards
            if (!isDarkVariant)
              Positioned(
                top: 2,
                left: 2,
                right: 2,
                height: height * 0.15,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(cornerRadius - 2),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withOpacity(0.3),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            // Card content
            Padding(
              padding: EdgeInsets.all(width * 0.1),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Rank and suit top-left
                  Text(
                    rankString,
                    style: TextStyle(
                      fontSize: width * 0.35,
                      fontWeight: FontWeight.bold,
                      color: suitColor,
                      height: 1,
                    ),
                  ),
                  Text(
                    suitSymbol,
                    style: TextStyle(
                      fontSize: width * 0.25,
                      color: suitColor,
                      height: 0.8,
                    ),
                  ),
                ],
              ),
            ),
            // Large centered suit symbol
            Center(
              child: Text(
                suitSymbol,
                style: TextStyle(
                  fontSize: width * 0.6,
                  color: suitColor.withOpacity(isDarkVariant ? 0.3 : 0.1),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Facedown card representation (back of card).
class FacedownCard extends StatelessWidget {
  final bool isSelected;
  final VoidCallback? onTap;
  final double width;
  final double height;
  final String? backDesign;

  const FacedownCard({
    Key? key,
    this.isSelected = false,
    this.onTap,
    this.width = 80,
    this.height = 120,
    this.backDesign,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: width,
        height: height,
        transform: isSelected
            ? Matrix4.translationValues(0, -8, 0)
            : Matrix4.identity(),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            if (isSelected)
              BoxShadow(
                color: AppColors.accentEnd.withOpacity(0.6),
                blurRadius: 16,
                spreadRadius: 2,
              )
            else
              const BoxShadow(
                color: Color.fromARGB(25, 0, 0, 0),
                blurRadius: 8,
                offset: Offset(0, 4),
              ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Back pattern (simplified - spade pattern)
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.accentStart.withOpacity(0.2),
                    AppColors.accentEnd.withOpacity(0.2),
                  ],
                ),
              ),
              child: Center(
                child: Icon(
                  Icons.gesture,
                  color: AppColors.accentHighlight.withOpacity(0.3),
                  size: width * 0.6,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
