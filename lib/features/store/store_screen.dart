import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../app/theme.dart';
import '../../core/widgets/index.dart';
import '../../models/game_models.dart';
import '../../services/audio_service.dart';
import '../../services/auth_service.dart';
import '../../services/shop_service.dart';
import '../../services/purchase_service.dart';

/// Store screen for purchasing items with coins/gems, featuring a premium gaming layout.
class StoreScreen extends StatefulWidget {
  const StoreScreen({Key? key}) : super(key: key);

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  int _selectedNavIndex = 2;
  String _selectedCategory = 'all';
  bool _isPurchasingGems = false;

  final categories = ['all', 'gems', 'themes', 'cards', 'emojis', 'cosmetics'];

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

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: AuthService().getUserProfileStream(),
      builder: (context, profileSnap) {
        if (!profileSnap.hasData) {
          return const Scaffold(
            backgroundColor: AppColors.bgPrimary,
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final profileData = profileSnap.data?.data() ?? {};
        final int userCoins = profileData['coins'] as int? ?? 0;
        final int userGems = profileData['gems'] as int? ?? 0;
        final List<String> unlockedItems = List<String>.from(profileData['unlockedItems'] as List<dynamic>? ?? []);

        final String equippedTheme = profileData['equippedTheme'] as String? ?? 'Classic Dark Theme';
        final String equippedCards = profileData['equippedCards'] as String? ?? 'Classic Cards';
        final String equippedEmoji = profileData['equippedEmoji'] as String? ?? '';
        final String equippedBack = profileData['equippedBack'] as String? ?? 'Purple Spade Back';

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
                    // Header with currency display & Restore Purchases button
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Text(
                                'STORE',
                                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1.5,
                                    ),
                              ),
                              const SizedBox(width: 12),
                              // Restore Purchases Button (Mandatory for Apple App Store Review Guideline 3.1.1)
                              GestureDetector(
                                onTap: () async {
                                  try {
                                    await PurchaseService().restorePurchases();
                                    if (mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text('Restauration des achats effectuée.'),
                                          backgroundColor: Color(0xFF10B981),
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    if (mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('Erreur de restauration: $e'),
                                          backgroundColor: const Color(0xFFEF4444),
                                        ),
                                      );
                                    }
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: AppColors.glassBorder),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(LucideIcons.refreshCw, size: 12, color: AppColors.textSecondary),
                                      const SizedBox(width: 4),
                                      Text(
                                        'RESTORE',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          // Currency capsules
                          Row(
                            children: [
                              _buildCurrencyCapsule(
                                icon: LucideIcons.coins,
                                value: '$userCoins',
                                color: AppColors.gold,
                                glowColor: AppColors.goldGlow,
                              ),
                              const SizedBox(width: 10),
                              _buildCurrencyCapsule(
                                icon: LucideIcons.gem,
                                value: '$userGems',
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
                    const SizedBox(height: 16),

                    // Store content view: Gem packs or Store items grid
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(24, 0, 24, 96),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_selectedCategory == 'all' || _selectedCategory == 'gems') ...[
                              _buildGemPacksSection(context),
                              const SizedBox(height: 24),
                            ],
                            if (_selectedCategory != 'gems') ...[
                              Text(
                                'SKINS & COSMÉTIQUES',
                                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.2,
                                      color: AppColors.textSecondary,
                                    ),
                              ),
                              const SizedBox(height: 12),
                              GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  childAspectRatio: 0.72,
                                  crossAxisSpacing: 14,
                                  mainAxisSpacing: 14,
                                ),
                                itemCount: filteredItems.length,
                                itemBuilder: (context, index) {
                                  final item = filteredItems[index];
                                  final String name = item['name'] as String;
                                  final String category = item['category'] as String;
                                  final bool isUnlocked = unlockedItems.contains(name);

                                  bool isEquipped = false;
                                  if (category == 'themes') {
                                    isEquipped = equippedTheme == name;
                                  } else if (category == 'cards') {
                                    isEquipped = equippedCards == name;
                                  } else if (category == 'emojis') {
                                    isEquipped = equippedEmoji == name;
                                  } else {
                                    isEquipped = equippedBack == name;
                                  }

                                  return _buildStoreItemCard(
                                    name: name,
                                    category: category,
                                    price: item['price'] as int,
                                    currency: item['currency'] as String,
                                    rarity: item['rarity'] as Rarity,
                                    desc: item['desc'] as String,
                                    isUnlocked: isUnlocked,
                                    isEquipped: isEquipped,
                                  );
                                },
                              ),
                            ],
                          ],
                        ),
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
      },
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
    required bool isUnlocked,
    required bool isEquipped,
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

    return Container(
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
          // Action Button row
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
            child: GestureDetector(
              onTap: () {
                if (isUnlocked) {
                  if (!isEquipped) {
                    ShopService().equipItem(itemName: name, category: category);
                  }
                } else {
                  _showPurchaseDialog(
                    name: name,
                    category: category,
                    price: price,
                    currency: currency,
                    rarity: rarity,
                    desc: desc,
                    rarityColor: rarityColor,
                    currencyColor: currencyColor,
                    currencyIcon: currencyIcon,
                  );
                }
              },
              child: Container(
                height: 34,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: isUnlocked
                      ? (isEquipped
                          ? AppGradients.primaryGradient
                          : LinearGradient(
                              colors: [Colors.white.withOpacity(0.1), Colors.white.withOpacity(0.05)],
                            ))
                      : (currency == 'coins'
                          ? const LinearGradient(
                              colors: [Color(0xFFEAB308), Color(0xFFCA8A04)],
                            )
                          : const LinearGradient(
                              colors: [Color(0xFF0EA5E9), Color(0xFF0284C7)],
                            )),
                  borderRadius: BorderRadius.circular(12),
                  border: isUnlocked && !isEquipped
                      ? Border.all(color: Colors.white.withOpacity(0.2))
                      : null,
                  boxShadow: [
                    if (!isUnlocked)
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
                    if (isUnlocked)
                      Text(
                        isEquipped ? 'EQUIPPED' : 'EQUIP',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: isEquipped ? Colors.white : Colors.white70,
                          letterSpacing: 0.5,
                        ),
                      )
                    else ...[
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
                  ],
                ),
              ),
            ),
          ),
        ],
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
                                      try {
                                        await ShopService().purchaseItem(
                                          itemName: name,
                                          price: price,
                                          currency: currency,
                                        );
                                        setDialogState(() {
                                          innerLoading = false;
                                          innerSuccess = true;
                                        });
                                      } catch (e) {
                                        setDialogState(() => innerLoading = false);
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(e.toString().replaceAll('Exception: ', '')),
                                            backgroundColor: AppColors.dangerStart,
                                          ),
                                        );
                                      }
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

  Widget _buildGemPacksSection(BuildContext context) {
    final gemPacks = PurchaseService.defaultGemPacks;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'BOUTIQUE DE GEMMES',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: AppColors.cyan,
                  ),
            ),
            if (_isPurchasingGems)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.cyan),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Column(
          children: gemPacks.map((pack) => _buildGemPackCard(context, pack)).toList(),
        ),
      ],
    );
  }

  Widget _buildGemPackCard(BuildContext context, GemPack pack) {
    final isWhale = pack.isBestValue;
    final isPro = pack.badgeText == 'POPULAIRE';

    final Color primaryAccent = isWhale
        ? AppColors.gold
        : isPro
            ? AppColors.cyan
            : AppColors.accentStart;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: _isPurchasingGems ? null : () => _handleBuyGemPack(pack),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.bgSecondary.withOpacity(0.6),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: primaryAccent.withOpacity(isWhale || isPro ? 0.6 : 0.2),
              width: isWhale ? 2 : 1,
            ),
            boxShadow: [
              if (isWhale)
                BoxShadow(
                  color: AppColors.gold.withOpacity(0.12),
                  blurRadius: 16,
                  spreadRadius: 1,
                ),
            ],
          ),
          child: Row(
            children: [
              // Gem Icon & Amount Badge
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: isWhale
                      ? AppGradients.goldGradient
                      : AppGradients.primaryGradient,
                  boxShadow: [
                    BoxShadow(
                      color: primaryAccent.withOpacity(0.4),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Center(
                  child: Icon(
                    LucideIcons.gem,
                    color: isWhale ? Colors.black : Colors.white,
                    size: 26,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          pack.title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        if (pack.badgeText != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: primaryAccent.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: primaryAccent.withOpacity(0.5)),
                            ),
                            child: Text(
                              pack.badgeText!,
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                color: primaryAccent,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${pack.gemsCount} Gemmes 💎',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.cyan,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      pack.description,
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Price Tag Button
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  gradient: isWhale
                      ? AppGradients.goldGradient
                      : isPro
                          ? AppGradients.primaryGradient
                          : null,
                  color: (!isWhale && !isPro) ? AppColors.surface : null,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: primaryAccent.withOpacity(0.5),
                  ),
                ),
                child: Text(
                  pack.priceLabel,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: isWhale ? Colors.black : Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleBuyGemPack(GemPack pack) async {
    setState(() => _isPurchasingGems = true);
    try {
      await PurchaseService().buyGemPack(pack);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${pack.gemsCount} Gemmes ajoutées à votre compte ! 💎'),
            backgroundColor: const Color(0xFF10B981),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Achat annulé ou indisponible: ${e.toString().replaceAll('Exception: ', '')}'),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isPurchasingGems = false);
    }
  }
}

class _GridPainter extends CustomPainter {
  final Color color;
  _GridPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withOpacity(0.2)
      ..strokeWidth = 0.5;

    for (double i = 0; i < size.width; i += 15) {
      canvas.drawLine(Offset(i, 0), Offset(i, size.height), paint);
    }
    for (double i = 0; i < size.height; i += 15) {
      canvas.drawLine(Offset(0, i), Offset(size.width, i), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CardBackPainter extends CustomPainter {
  final Color color;
  _CardBackPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withOpacity(0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    // Draw diamond grid/spade design on back
    final path = Path()
      ..moveTo(size.width / 2, 10)
      ..lineTo(size.width - 10, size.height / 2)
      ..lineTo(size.width / 2, size.height - 10)
      ..lineTo(10, size.height / 2)
      ..close();

    canvas.drawPath(path, paint);
    canvas.drawCircle(Offset(size.width / 2, size.height / 2), 8, paint..style = PaintingStyle.fill);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
