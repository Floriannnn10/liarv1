import 'package:flutter/material.dart';
import '../../app/theme.dart';

enum Rarity { common, rare, epic, legendary }

/// Rarity indicator chip with colored border and label.
class RarityChip extends StatelessWidget {
  final Rarity rarity;
  final double height;
  final double fontSize;

  const RarityChip({
    Key? key,
    required this.rarity,
    this.height = 28,
    this.fontSize = 12,
  }) : super(key: key);

  Color _getColor() {
    switch (rarity) {
      case Rarity.common:
        return AppColors.rarityCommon;
      case Rarity.rare:
        return AppColors.rarityRare;
      case Rarity.epic:
        return AppColors.rarityEpic;
      case Rarity.legendary:
        return AppColors.rarityLegendary;
    }
  }

  String _getLabel() {
    return rarity.name[0].toUpperCase() + rarity.name.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final color = _getColor();
    final label = _getLabel();

    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        border: Border.all(color: color, width: 1),
        borderRadius: BorderRadius.circular(height / 2),
        color: color.withOpacity(0.1),
      ),
      child: Center(
        child: Text(
          label,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            color: color,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
}
