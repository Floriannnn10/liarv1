import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme.dart';
import '../../core/widgets/index.dart';

/// Store screen for purchasing items with coins/gems.
class StoreScreen extends StatefulWidget {
  const StoreScreen({Key? key}) : super(key: key);

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  int _selectedNavIndex = 2;
  String _selectedCategory = 'all';

  final categories = ['all', 'themes', 'cards', 'emojis', 'cosmetics'];
  final storeItems = [
    {
      'name': 'Neon City Theme',
      'price': 250,
      'currency': 'coins',
      'rarity': Rarity.rare,
    },
    {
      'name': 'Gold Card Set',
      'price': 15,
      'currency': 'gems',
      'rarity': Rarity.legendary,
    },
    {
      'name': 'Minimalist Theme',
      'price': 200,
      'currency': 'coins',
      'rarity': Rarity.common,
    },
    {
      'name': 'Galaxy Theme',
      'price': 20,
      'currency': 'gems',
      'rarity': Rarity.epic,
    },
  ];

  @override
  Widget build(BuildContext context) {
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
                // Header with currency display
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'STORE',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.gold.withOpacity(0.1),
                              border: Border.all(color: AppColors.gold),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  LucideIcons.coins,
                                  color: AppColors.gold,
                                  size: 16,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '1,450',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(color: AppColors.gold),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accentEnd.withOpacity(0.1),
                              border: Border.all(color: AppColors.accentEnd),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  LucideIcons.gem,
                                  color: AppColors.accentEnd,
                                  size: 16,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '38',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(color: AppColors.accentEnd),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Category tabs
                SizedBox(
                  height: 48,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Row(
                      children: List.generate(
                        categories.length,
                        (index) {
                          final category = categories[index];
                          final isSelected = _selectedCategory == category;

                          return Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: GestureDetector(
                              onTap: () =>
                                  setState(() => _selectedCategory = category),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  gradient: isSelected
                                      ? AppGradients.primaryGradient
                                      : null,
                                  color: isSelected
                                      ? null
                                      : AppColors.surface.withOpacity(0.5),
                                  border: Border.all(
                                    color: isSelected
                                        ? AppColors.accentHighlight
                                            .withOpacity(0.5)
                                        : AppColors.textSecondary
                                            .withOpacity(0.2),
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  category.toUpperCase(),
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: isSelected
                                            ? AppColors.textPrimary
                                            : AppColors.textSecondary,
                                      ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                // Items grid
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.85,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: storeItems.length,
                    itemBuilder: (context, index) {
                      final item = storeItems[index];
                      return _buildStoreItemCard(
                        name: item['name'] as String,
                        price: item['price'] as int,
                        currency: item['currency'] as String,
                        rarity: item['rarity'] as Rarity,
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
              if (index == _selectedNavIndex) return;
              setState(() => _selectedNavIndex = index);
              switch (index) {
                case 0:
                  context.go('/home');
                  break;
                case 1:
                  context.go('/friends');
                  break;
                case 2:
                  context.go('/store');
                  break;
                case 3:
                  context.go('/profile');
                  break;
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStoreItemCard({
    required String name,
    required int price,
    required String currency,
    required Rarity rarity,
  }) {
    final currencyColor =
        currency == 'coins' ? AppColors.gold : AppColors.accentEnd;
    final currencyIcon =
        currency == 'coins' ? LucideIcons.coins : LucideIcons.gem;

    return GlassCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Item thumbnail placeholder
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadii.large),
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
                  LucideIcons.image,
                  color: AppColors.textSecondary,
                  size: 40,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Item name
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              name,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 8),
          // Rarity chip
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: RarityChip(
              rarity: rarity,
              height: 20,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 12),
          // Price button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: SizedBox(
              width: double.infinity,
              height: 32,
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: currencyColor),
                  borderRadius: BorderRadius.circular(8),
                  color: currencyColor.withOpacity(0.1),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      currencyIcon,
                      color: currencyColor,
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$price',
                      style: Theme.of(context)
                          .textTheme
                          .labelSmall
                          ?.copyWith(color: currencyColor),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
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
