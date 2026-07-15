import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../app/theme.dart';
import '../../core/widgets/index.dart';
import '../../models/game_models.dart';

/// Customization screen for card designs, card backs, themes, and emotions.
class CustomizationScreen extends StatefulWidget {
  const CustomizationScreen({Key? key}) : super(key: key);

  @override
  State<CustomizationScreen> createState() => _CustomizationScreenState();
}

class _CustomizationScreenState extends State<CustomizationScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _selectedNavIndex = 0;
  String _selectedCardDesign = 'white';
  String _selectedCardBack = 'purple';
  String _selectedTheme = 'neon_city';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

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
                        'CUSTOMIZE',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(width: 40),
                    ],
                  ),
                ),
                // Tab bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: GlassCard(
                    padding: EdgeInsets.zero,
                    child: TabBar(
                      controller: _tabController,
                      labelColor: AppColors.textPrimary,
                      unselectedLabelColor: AppColors.textSecondary,
                      indicator: BoxDecoration(
                        gradient: AppGradients.primaryGradient,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      labelPadding: const EdgeInsets.all(10),
                      tabs: const [
                        Text('CARDS', style: TextStyle(fontSize: 12)),
                        Text('BACKS', style: TextStyle(fontSize: 12)),
                        Text('THEMES', style: TextStyle(fontSize: 12)),
                        Text('EMOJIS', style: TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                // Tab content
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildCardDesignsTab(),
                      _buildCardBacksTab(),
                      _buildThemesTab(),
                      _buildEmojisTab(),
                    ],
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

  Widget _buildCardDesignsTab() {
    final designs = [
      ('white', 'White', AppColors.cardFace),
      ('spade', 'Spade Neon', AppColors.accentStart),
      ('heart', 'Heart Neon', AppColors.dangerStart),
      ('club', 'Club Neon', AppColors.accentStart),
    ];

    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.7,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: designs.length,
      itemBuilder: (context, index) {
        final (id, label, color) = designs[index];
        final isSelected = _selectedCardDesign == id;

        return GestureDetector(
          onTap: () => setState(() => _selectedCardDesign = id),
          child: Column(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadii.medium),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.accentEnd
                          : AppColors.accentHighlight.withOpacity(0.2),
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Card preview
                      PlayingCard(
                        rank: CardRank.ace,
                        suit: CardSuit.spades,
                        isDarkVariant: id != 'white',
                        width: 60,
                        height: 90,
                      ),
                      if (isSelected)
                        Positioned(
                          bottom: 8,
                          right: 8,
                          child: Container(
                            width: 24,
                            height: 24,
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
                            child: const Icon(
                              LucideIcons.check,
                              color: AppColors.textPrimary,
                              size: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCardBacksTab() {
    final backs = [
      ('purple', 'Purple Spade'),
      ('gold', 'Gold Pattern'),
      ('cyan', 'Cyan Spade'),
      ('green', 'Green Pattern'),
    ];

    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.7,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: backs.length,
      itemBuilder: (context, index) {
        final (id, label) = backs[index];
        final isSelected = _selectedCardBack == id;

        return GestureDetector(
          onTap: () => setState(() => _selectedCardBack = id),
          child: Column(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadii.medium),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.accentEnd
                          : AppColors.accentHighlight.withOpacity(0.2),
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      FacedownCard(
                        width: 60,
                        height: 90,
                      ),
                      if (isSelected)
                        Positioned(
                          bottom: 8,
                          right: 8,
                          child: Container(
                            width: 24,
                            height: 24,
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
                            child: const Icon(
                              LucideIcons.check,
                              color: AppColors.textPrimary,
                              size: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildThemesTab() {
    final themes = [
      ('neon_city', 'Neon City'),
      ('minimalist', 'Minimalist'),
      ('cyber_arena', 'Cyber Arena'),
      ('zen_garden', 'Zen Garden', true),
      ('galaxy', 'Galaxy'),
      ('dark_royal', 'Dark Royal', true),
    ];

    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.8,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: themes.length,
      itemBuilder: (context, index) {
        final (id, label, isLocked) =
            themes[index] as (String, String, bool?);

        return ThemeTile(
          label: label,
          isSelected: _selectedTheme == id,
          isLocked: isLocked ?? false,
          onTap: () => setState(() => _selectedTheme = id),
        );
      },
    );
  }

  Widget _buildEmojisTab() {
    final emojis = ['😎', '😏', '😂', '😱', '😡', '👏'];

    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: emojis.length,
      itemBuilder: (context, index) {
        final emoji = emojis[index];

        return GestureDetector(
          onTap: () {
            // TODO: Use emoji
          },
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border.all(
                color: AppColors.accentHighlight.withOpacity(0.3),
              ),
              borderRadius: BorderRadius.circular(AppRadii.medium),
            ),
            child: Center(
              child: Text(
                emoji,
                style: const TextStyle(fontSize: 48),
              ),
            ),
          ),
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
