import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../app/theme.dart';
import '../../core/widgets/index.dart';

/// Inventory screen showing owned customization items.
class InventoryScreen extends StatefulWidget {
  const InventoryScreen({Key? key}) : super(key: key);

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  int _selectedNavIndex = 0;

  @override
  Widget build(BuildContext context) {
    final items = [
      {
        'name': 'Neon City Theme',
        'rarity': Rarity.rare,
        'isEquipped': true,
        'type': 'theme',
      },
      {
        'name': 'Gold Card Set',
        'rarity': Rarity.legendary,
        'isEquipped': false,
        'type': 'cards',
      },
      {
        'name': 'Minimalist Theme',
        'rarity': Rarity.common,
        'isEquipped': false,
        'type': 'theme',
      },
      {
        'name': 'Purple Spade Back',
        'rarity': Rarity.epic,
        'isEquipped': true,
        'type': 'back',
      },
    ];

    return Scaffold(
      backgroundColor: AppColors.bgPrimary,
      body: Stack(
        children: [
          // Nebula background
          Positioned.fill(
            child: _buildNebulaBackground(),
          ),
          // Main content
          SafeArea(
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GlassIconButton(
                        icon: LucideIcons.arrowLeft,
                        size: 40,
                        onPressed: () {
                          // TODO: Navigate back
                        },
                      ),
                      Text(
                        'INVENTORY',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(width: 40),
                    ],
                  ),
                ),
                // Items grid
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 1.0,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return _buildInventoryItem(
                        name: item['name'] as String,
                        rarity: item['rarity'] as Rarity,
                        isEquipped: item['isEquipped'] as bool,
                        type: item['type'] as String,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          // Bottom navigation
          BottomNav(
            currentIndex: _selectedNavIndex,
            onTap: (index) {
              setState(() => _selectedNavIndex = index);
              // TODO: Navigate based on index
            },
          ),
        ],
      ),
    );
  }

  Widget _buildInventoryItem({
    required String name,
    required Rarity rarity,
    required bool isEquipped,
    required String type,
  }) {
    final rarityColor = _getRarityColor(rarity);

    return GestureDetector(
      onTap: () {
        // TODO: Equip item
      },
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.medium),
              border: Border.all(
                color: rarityColor.withOpacity(0.5),
                width: 2,
              ),
              color: AppColors.surface,
              boxShadow: [
                BoxShadow(
                  color: rarityColor.withOpacity(0.3),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Item icon/preview area
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: rarityColor.withOpacity(0.1),
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(AppRadii.medium - 2),
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        _getItemIcon(type),
                        color: rarityColor,
                        size: 40,
                      ),
                    ),
                  ),
                ),
                // Item info
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      RarityChip(
                        rarity: rarity,
                        height: 18,
                        fontSize: 9,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Equipped badge
          if (isEquipped)
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.success,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.success.withOpacity(0.6),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Text(
                  'EQUIPPED',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textPrimary,
                        fontSize: 9,
                      ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Color _getRarityColor(Rarity rarity) {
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

  IconData _getItemIcon(String type) {
    switch (type) {
      case 'theme':
        return LucideIcons.palette;
      case 'cards':
        return LucideIcons.spade;
      case 'back':
        return LucideIcons.layers;
      default:
        return LucideIcons.gift;
    }
  }

  Widget _buildNebulaBackground() {
    return Container(
      color: AppColors.bgPrimary,
      child: Stack(
        children: [
          Positioned(
            top: 100,
            right: -50,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.accentStart.withOpacity(0.08),
                    AppColors.accentStart.withOpacity(0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 200,
            left: -100,
            child: Container(
              width: 400,
              height: 400,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.accentEnd.withOpacity(0.06),
                    AppColors.accentEnd.withOpacity(0.0),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
