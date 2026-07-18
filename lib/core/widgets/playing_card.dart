import 'package:flutter/material.dart';
import '../../app/theme.dart';
import '../../models/game_models.dart';

/// Realistic playing card widget with rank, suit, and double corner indicators.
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

  Color get suitColor => suit.isRed ? const Color(0xFFEF4444) : const Color(0xFF1E293B);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: isDarkVariant ? const Color(0xFF1E1B4B) : Colors.white,
          borderRadius: BorderRadius.circular(cornerRadius),
          border: Border.all(
            color: isSelected ? AppColors.accentHighlight : const Color(0xFFE2E8F0),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            if (isSelected)
              BoxShadow(
                color: AppColors.accentHighlight.withOpacity(0.6),
                blurRadius: 12,
                spreadRadius: 1,
              )
            else
              BoxShadow(
                color: Colors.black.withOpacity(0.15),
                blurRadius: 6,
                offset: const Offset(0, 3),
              ),
          ],
        ),
        child: Stack(
          children: [
            // Top-left indicator
            Positioned(
              top: 6,
              left: 6,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    rankString,
                    style: TextStyle(
                      fontSize: width * 0.22,
                      fontWeight: FontWeight.w900,
                      color: suitColor,
                      height: 1,
                    ),
                  ),
                  Text(
                    suitSymbol,
                    style: TextStyle(
                      fontSize: width * 0.16,
                      color: suitColor,
                      height: 1,
                    ),
                  ),
                ],
              ),
            ),
            // Bottom-right indicator (inverted)
            Positioned(
              bottom: 6,
              right: 6,
              child: RotatedBox(
                quarterTurns: 2,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      rankString,
                      style: TextStyle(
                        fontSize: width * 0.22,
                        fontWeight: FontWeight.w900,
                        color: suitColor,
                        height: 1,
                      ),
                    ),
                    Text(
                      suitSymbol,
                      style: TextStyle(
                        fontSize: width * 0.16,
                        color: suitColor,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Large center suit icon
            Center(
              child: Text(
                suitSymbol,
                style: TextStyle(
                  fontSize: width * 0.45,
                  color: suitColor.withOpacity(0.12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Facedown card representation with a premium neon-purple glowing design.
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
        duration: const Duration(milliseconds: 150),
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: const Color(0xFF110C24), // Very dark purple
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected 
                ? AppColors.accentHighlight 
                : const Color(0xFF8B5CF6).withOpacity(0.4),
            width: isSelected ? 2 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected 
                  ? AppColors.accentHighlight.withOpacity(0.4) 
                  : const Color(0xFF8B5CF6).withOpacity(0.15),
              blurRadius: isSelected ? 12 : 6,
              spreadRadius: isSelected ? 1 : 0,
            ),
          ],
        ),
        child: Center(
          child: Text(
            '♠',
            style: TextStyle(
              fontSize: width * 0.45,
              color: const Color(0xFFD8B4FE), // Glowing light violet spade
              shadows: [
                Shadow(
                  color: const Color(0xFF8B5CF6).withOpacity(0.8),
                  blurRadius: 8,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
