import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme.dart';
import '../../core/widgets/index.dart';
import '../../models/game_models.dart';

import '../../services/audio_service.dart';

/// Store screen for purchasing items with coins/gems, featuring a premium gaming layout.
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
      'category': 'themes',
      'price': 250,
      'currency': 'coins',
      'rarity': Rarity.rare,
      'desc': 'Infuse your game table with bright neon signs and cyberpunk vibes.',
    },
    {
      'name': 'Gold Card Set',
      'category': 'cards',
      'price': 15,
      'currency': 'gems',
      'rarity': Rarity.legendary,
      'desc': 'Stand out with pure golden cards and customized metallic animations.',
    },
    {
      'name': 'Galaxy Theme',
      'category': 'themes',
      'price': 20,
      'currency': 'gems',
      'rarity': Rarity.epic,
      'desc': 'Play in the stars with animated nebula gradients and cosmic particles.',
    },
    {
      'name': 'Retro 8-Bit Back',
      'category': 'cosmetics',
      'price': 18,
      'currency': 'gems',
      'rarity': Rarity.epic,
      'desc': 'Retro pixel art spade pattern back design for old-school gamers.',
    },
    {
      'name': 'Devil Smirk Emoji',
      'category': 'emojis',
      'price': 150,
      'currency': 'coins',
      'rarity': Rarity.rare,
      'desc': 'Perfect reaction emoji for when you are about to pull off a massive bluff.',
    },
    {
      'name': 'Angel Face Emoji',
      'category': 'emojis',
      'price': 80,
      'currency': 'coins',
      'rarity': Rarity.common,
      'desc': 'Look completely innocent when declaring a card you do not hold.',
    },
  ];

  @override
  void initState() {
    super.initState();
    AudioService().playLobby();
  }

  @override
  Widget build(BuildContext context) {
    // Filter items based on selected category
    final filteredItems = _selectedCategory == 'all'
        ? storeItems
        : storeItems.where((item) => item['category'] == _selectedCategory).toList();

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
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'STORE',
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.5,
                            ),
                      ),
                      // Currency capsules
                      Row(
                        children: [
                          _buildCurrencyCapsule(
                            icon: LucideIcons.coins,
                            value: '1,450',
                            color: AppColors.gold,
                            glowColor: AppColors.goldGlow,
                          ),
                          const SizedBox(width: 10),
                          _buildCurrencyCapsule(
                            icon: LucideIcons.gem,
                            value: '38',
                            color: AppColors.cyan,
                            glowColor: AppColors.cyan,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Category scrollable tabs
                SizedBox(
                  height: 50,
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
                            padding: const EdgeInsets.only(right: 10),
                            child: GestureDetector(
                              onTap: () => setState(() => _selectedCategory = category),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  gradient: isSelected
                                      ? AppGradients.primaryGradient
                                      : null,
                                  color: isSelected
                                      ? null
                                      : AppColors.surface.withOpacity(0.6),
                                  border: Border.all(
                                    color: isSelected
                                        ? AppColors.accentHighlight
                                        : AppColors.glassBorder,
                                    width: isSelected ? 1.5 : 1,
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: isSelected
                                      ? [
                                          BoxShadow(
                                            color: AppColors.accentEnd.withOpacity(0.3),
                                            blurRadius: 10,
                                            offset: const Offset(0, 4),
                                          )
                                        ]
                                      : null,
                                ),
                                child: Text(
                                  category.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                                    color: isSelected
                                        ? AppColors.textPrimary
                                        : AppColors.textSecondary,
                                    letterSpacing: 1.0,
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
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 96),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.72,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                    ),
                    itemCount: filteredItems.length,
                    itemBuilder: (context, index) {
                      final item = filteredItems[index];
                      return _buildStoreItemCard(
                        name: item['name'] as String,
                        category: item['category'] as String,
                        price: item['price'] as int,
                        currency: item['currency'] as String,
                        rarity: item['rarity'] as Rarity,
                        desc: item['desc'] as String,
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

  Widget _buildCurrencyCapsule({
    required IconData icon,
    required String value,
    required Color color,
    required Color glowColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.bgSecondary.withOpacity(0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withOpacity(0.3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: glowColor.withOpacity(0.08),
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: color,
            size: 15,
          ),
          const SizedBox(width: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStoreItemCard({
    required String name,
    required String category,
    required int price,
    required String currency,
    required Rarity rarity,
    required String desc,
  }) {
    final currencyColor = currency == 'coins' ? AppColors.gold : AppColors.cyan;
    final currencyIcon = currency == 'coins' ? LucideIcons.coins : LucideIcons.gem;

    final rarityColor = rarity == Rarity.legendary
        ? AppColors.rarityLegendary
        : rarity == Rarity.epic
            ? AppColors.rarityEpic
            : rarity == Rarity.rare
                ? AppColors.rarityRare
                : AppColors.rarityCommon;

    return GestureDetector(
      onTap: () => _showPurchaseDialog(
        name: name,
        category: category,
        price: price,
        currency: currency,
        rarity: rarity,
        desc: desc,
        rarityColor: rarityColor,
        currencyColor: currencyColor,
        currencyIcon: currencyIcon,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.bgSecondary.withOpacity(0.4),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: rarityColor.withOpacity(rarity == Rarity.legendary || rarity == Rarity.epic ? 0.4 : 0.15),
            width: rarity == Rarity.legendary || rarity == Rarity.epic ? 1.8 : 1.2,
          ),
          boxShadow: [
            if (rarity == Rarity.legendary)
              BoxShadow(
                color: AppColors.rarityLegendary.withOpacity(0.06),
                blurRadius: 12,
                spreadRadius: 1,
              ),
            if (rarity == Rarity.epic)
              BoxShadow(
                color: AppColors.rarityEpic.withOpacity(0.06),
                blurRadius: 12,
                spreadRadius: 1,
              ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Preview card background
            Expanded(
              child: Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: AppColors.bgPrimary.withOpacity(0.5),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Center(
                    child: _buildItemPreview(name, category, rarityColor),
                  ),
                ),
              ),
            ),
            // Item details
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                name,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 4),
            // Rarity details row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                rarity.name.toUpperCase(),
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: rarityColor,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            const SizedBox(height: 10),
            // Price Tag Button row
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: Container(
                height: 34,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: currency == 'coins'
                      ? const LinearGradient(
                          colors: [Color(0xFFEAB308), Color(0xFFCA8A04)],
                        )
                      : const LinearGradient(
                          colors: [Color(0xFF0EA5E9), Color(0xFF0284C7)],
                        ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: currencyColor.withOpacity(0.2),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    )
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      currencyIcon,
                      color: Colors.white,
                      size: 13,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$price',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemPreview(String name, String category, Color rarityColor) {
    if (category == 'themes') {
      // Draw themed preview
      final colors = name.contains('Neon')
          ? [const Color(0xFF1D0E45), const Color(0xFF0F0728)]
          : [const Color(0xFF081C33), const Color(0xFF030A14)];

      return Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Grid lines overlay
            Positioned.fill(
              child: Opacity(
                opacity: 0.15,
                child: CustomPaint(
                  painter: _GridPainter(rarityColor),
                ),
              ),
            ),
            Icon(
              LucideIcons.layoutTemplate,
              color: rarityColor.withOpacity(0.7),
              size: 36,
            ),
          ],
        ),
      );
    } else if (category == 'cards') {
      // Draw playing card decks stacked
      return Stack(
        alignment: Alignment.center,
        children: [
          Transform.translate(
            offset: const Offset(-8, 4),
            child: Transform.rotate(
              angle: -0.15,
              child: _buildMiniCardFront(rarityColor, true),
            ),
          ),
          Transform.translate(
            offset: const Offset(8, 4),
            child: Transform.rotate(
              angle: 0.15,
              child: _buildMiniCardFront(rarityColor, false),
            ),
          ),
          _buildMiniCardFront(rarityColor, false),
        ],
      );
    } else if (category == 'emojis') {
      // Render emoji character
      final emoji = name.contains('Devil') ? '😈' : '😇';
      return Text(
        emoji,
        style: const TextStyle(fontSize: 40),
      );
    } else {
      // Cosmetics (Card back design)
      return Container(
        width: double.infinity,
        height: double.infinity,
        margin: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.bgSecondary,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: rarityColor.withOpacity(0.6), width: 1.5),
        ),
        child: CustomPaint(
          painter: _CardBackPainter(rarityColor),
        ),
      );
    }
  }

  Widget _buildMiniCardFront(Color accent, bool isInkRed) {
    return Container(
      width: 42,
      height: 64,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 4,
            offset: const Offset(1, 2),
          ),
        ],
      ),
      child: Center(
        child: Text(
          'A♠',
          style: TextStyle(
            color: isInkRed ? AppColors.cardInkRed : AppColors.cardInkBlack,
            fontWeight: FontWeight.w900,
            fontSize: 16,
          ),
        ),
      ),
    );
  }

  void _showPurchaseDialog({
    required String name,
    required String category,
    required int price,
    required String currency,
    required Rarity rarity,
    required String desc,
    required Color rarityColor,
    required Color currencyColor,
    required IconData currencyIcon,
  }) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        bool innerLoading = false;
        bool innerSuccess = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.bgSecondary,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: AppColors.glassBorder, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.5),
                      blurRadius: 24,
                    )
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!innerSuccess) ...[
                      // Item graphic preview
                      Container(
                        width: 110,
                        height: 110,
                        decoration: BoxDecoration(
                          color: AppColors.bgPrimary.withOpacity(0.6),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: rarityColor.withOpacity(0.4), width: 1.5),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          child: Center(child: _buildItemPreview(name, category, rarityColor)),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Rarity badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: rarityColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: rarityColor.withOpacity(0.4)),
                        ),
                        child: Text(
                          rarity.name.toUpperCase(),
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            color: rarityColor,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Item name
                      Text(
                        name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Description
                      Text(
                        desc,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 24),
                      // Action buttons
                      Row(
                        children: [
                          Expanded(
                            child: GlassIconButton(
                              icon: LucideIcons.x,
                              size: 48,
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: GestureDetector(
                              onTap: innerLoading
                                  ? null
                                  : () async {
                                      setDialogState(() => innerLoading = true);
                                      // Simulate buying delay
                                      await Future.delayed(const Duration(milliseconds: 1200));
                                      setDialogState(() {
                                        innerLoading = false;
                                        innerSuccess = true;
                                      });
                                    },
                              child: Container(
                                height: 48,
                                decoration: BoxDecoration(
                                  gradient: currency == 'coins'
                                      ? const LinearGradient(
                                          colors: [Color(0xFFEAB308), Color(0xFFCA8A04)],
                                        )
                                      : const LinearGradient(
                                          colors: [Color(0xFF0EA5E9), Color(0xFF0284C7)],
                                        ),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Center(
                                  child: innerLoading
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                          ),
                                        )
                                      : Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            const Text(
                                              'UNLOCK ',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w900,
                                                color: Colors.white,
                                                letterSpacing: 0.5,
                                              ),
                                            ),
                                            Icon(currencyIcon, size: 13, color: Colors.white),
                                            Text(
                                              ' $price',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w900,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      // Success Animation state
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: AppColors.success.withOpacity(0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          LucideIcons.check,
                          color: AppColors.success,
                          size: 40,
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'PURCHASE SUCCESSFUL',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: AppColors.success,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'You unlocked $name! It is now equipped and available in your Inventory.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: PrimaryButton(
                          text: 'AWESOME',
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ),
                    ]
                  ],
                ),
              ),
            );
          },
        );
      },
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

class _GridPainter extends CustomPainter {
  final Color gridColor;
  _GridPainter(this.gridColor);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = gridColor.withOpacity(0.2)
      ..strokeWidth = 0.5;

    const spacing = 10.0;
    for (double i = 0; i < size.width; i += spacing) {
      canvas.drawLine(Offset(i, 0), Offset(i, size.height), paint);
    }
    for (double i = 0; i < size.height; i += spacing) {
      canvas.drawLine(Offset(0, i), Offset(size.width, i), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CardBackPainter extends CustomPainter {
  final Color accentColor;
  _CardBackPainter(this.accentColor);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = accentColor.withOpacity(0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    // Draw card back geometric lines
    canvas.drawRect(Rect.fromLTRB(4, 4, size.width - 4, size.height - 4), paint);
    canvas.drawLine(const Offset(4, 4), Offset(size.width - 4, size.height - 4), paint);
    canvas.drawLine(Offset(4, size.height - 4), Offset(size.width - 4, 4), paint);
    canvas.drawCircle(Offset(size.width / 2, size.height / 2), 16, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
