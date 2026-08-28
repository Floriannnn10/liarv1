import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../app/theme.dart';
import '../../core/widgets/index.dart';
import '../../models/game_models.dart';
import '../../services/auth_service.dart';

/// Customization screen for card designs, card backs, themes, and emotions.
class CustomizationScreen extends StatefulWidget {
  const CustomizationScreen({Key? key}) : super(key: key);

  @override
  State<CustomizationScreen> createState() => _CustomizationScreenState();
}

class _CustomizationScreenState extends State<CustomizationScreen> {
  String _selectedCardDesign = 'spades'; // suit-based card design selection
  String _selectedCardBack = 'purple';
  String _selectedTheme = 'neon_city';
  String _selectedEmoji = '😎';
  bool _isSaving = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadInitialCustomizations();
  }

  Future<void> _loadInitialCustomizations() async {
    final uid = AuthService().currentUser?.uid;
    if (uid == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (doc.exists && mounted) {
        final data = doc.data();
        if (data != null) {
          setState(() {
            _selectedCardDesign = data['cardDesign'] ?? 'spades';
            _selectedCardBack = data['cardBack'] ?? 'purple';
            _selectedTheme = data['themeTable'] ?? 'neon_city';
            _selectedEmoji = data['reactionEmoji'] ?? '😎';
          });
        }
      }
    } catch (e) {
      // ignore
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveCustomizations() async {
    setState(() => _isSaving = true);
    final uid = AuthService().currentUser?.uid;
    if (uid == null) {
      if (mounted) setState(() => _isSaving = false);
      return;
    }
    try {
      await AuthService().updateUserProfile({
        'cardDesign': _selectedCardDesign,
        'cardBack': _selectedCardBack,
        'themeTable': _selectedTheme,
        'reactionEmoji': _selectedEmoji,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Customization saved successfully!'),
            backgroundColor: Color(0xFF10B981),
          ),
        );
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/home');
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save customization: $e'),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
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
                // Premium Header
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                  child: Row(
                    children: [
                      GlassIconButton(
                        icon: LucideIcons.arrowLeft,
                        size: 40,
                        onPressed: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go('/home');
                          }
                        },
                      ),
                      const SizedBox(width: 16),
                      Text(
                        'CUSTOMIZATION',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.5,
                            ),
                      ),
                    ],
                  ),
                ),
                
                // Scrollable sections or Loader
                Expanded(
                  child: _isLoading
                      ? const Center(
                          child: EvilSpadeLoader(
                            size: 64,
                            message: 'Loading customized gear...',
                          ),
                        )
                      : SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // 1. LIAR! MOMENT
                              _buildSectionHeader('LIAR! MOMENT'),
                              const SizedBox(height: 12),
                              const _LiarMomentPreview(),
                              const SizedBox(height: 28),

                              // 2. CARD DESIGN
                              _buildSectionHeader('CARD DESIGN'),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  _CustomCardDesignItem(
                                    suit: CardSuit.spades,
                                    isSelected: _selectedCardDesign == 'spades',
                                    onTap: () => setState(() => _selectedCardDesign = 'spades'),
                                  ),
                                  _CustomCardDesignItem(
                                    suit: CardSuit.hearts,
                                    isSelected: _selectedCardDesign == 'hearts',
                                    onTap: () => setState(() => _selectedCardDesign = 'hearts'),
                                  ),
                                  _CustomCardDesignItem(
                                    suit: CardSuit.diamonds,
                                    isSelected: _selectedCardDesign == 'diamonds',
                                    onTap: () => setState(() => _selectedCardDesign = 'diamonds'),
                                  ),
                                  _CustomCardDesignItem(
                                    suit: CardSuit.clubs,
                                    isSelected: _selectedCardDesign == 'clubs',
                                    onTap: () => setState(() => _selectedCardDesign = 'clubs'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 28),

                              // 3. CARD BACKS
                              _buildSectionHeader('CARD BACKS'),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  FacedownCard(
                                    backDesign: 'purple',
                                    isSelected: _selectedCardBack == 'purple',
                                    onTap: () => setState(() => _selectedCardBack = 'purple'),
                                    width: 70,
                                    height: 105,
                                  ),
                                  FacedownCard(
                                    backDesign: 'gold',
                                    isSelected: _selectedCardBack == 'gold',
                                    onTap: () => setState(() => _selectedCardBack = 'gold'),
                                    width: 70,
                                    height: 105,
                                  ),
                                  FacedownCard(
                                    backDesign: 'blue',
                                    isSelected: _selectedCardBack == 'blue',
                                    onTap: () => setState(() => _selectedCardBack = 'blue'),
                                    width: 70,
                                    height: 105,
                                  ),
                                  FacedownCard(
                                    backDesign: 'green',
                                    isSelected: _selectedCardBack == 'green',
                                    onTap: () => setState(() => _selectedCardBack = 'green'),
                                    width: 70,
                                    height: 105,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 28),

                              // 4. EMOTIONS / REACTIONS
                              _buildSectionHeader('EMOTIONS / REACTIONS'),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  '😎', '😏', '😂', '😱', '😡', '👏'
                                ].map((emoji) => _CustomEmojiItem(
                                  emoji: emoji,
                                  isSelected: _selectedEmoji == emoji,
                                  onTap: () => setState(() => _selectedEmoji = emoji),
                                )).toList(),
                              ),
                              const SizedBox(height: 28),

                              // 5. THEMES / TABLES
                              _buildSectionHeader('THEMES / TABLES'),
                              const SizedBox(height: 12),
                              GridView.count(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                crossAxisCount: 2,
                                childAspectRatio: 1.5,
                                crossAxisSpacing: 14,
                                mainAxisSpacing: 14,
                                children: [
                                  _ThemeTableCard(
                                    id: 'neon_city',
                                    label: 'Neon City',
                                    isSelected: _selectedTheme == 'neon_city',
                                    isLocked: false,
                                    onTap: () => setState(() => _selectedTheme = 'neon_city'),
                                  ),
                                  _ThemeTableCard(
                                    id: 'minimalist',
                                    label: 'Minimalist',
                                    isSelected: _selectedTheme == 'minimalist',
                                    isLocked: false,
                                    onTap: () => setState(() => _selectedTheme = 'minimalist'),
                                  ),
                                  _ThemeTableCard(
                                    id: 'cyber_arena',
                                    label: 'Cyber Arena',
                                    isSelected: _selectedTheme == 'cyber_arena',
                                    isLocked: false,
                                    onTap: () => setState(() => _selectedTheme = 'cyber_arena'),
                                  ),
                                  _ThemeTableCard(
                                    id: 'zen_garden',
                                    label: 'Zen Garden',
                                    isSelected: _selectedTheme == 'zen_garden',
                                    isLocked: true,
                                    onTap: () => setState(() => _selectedTheme = 'zen_garden'),
                                  ),
                                  _ThemeTableCard(
                                    id: 'galaxy',
                                    label: 'Galaxy',
                                    isSelected: _selectedTheme == 'galaxy',
                                    isLocked: false,
                                    onTap: () => setState(() => _selectedTheme = 'galaxy'),
                                  ),
                                  _ThemeTableCard(
                                    id: 'dark_royal',
                                    label: 'Dark Royal',
                                    isSelected: _selectedTheme == 'dark_royal',
                                    isLocked: true,
                                    onTap: () => setState(() => _selectedTheme = 'dark_royal'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                ),

                // Save button
                if (!_isLoading)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0B071E),
                      border: Border(
                        top: BorderSide(color: Colors.white.withOpacity(0.08)),
                      ),
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: PrimaryButton(
                        text: 'SAVE CUSTOMIZATION',
                        onPressed: _saveCustomizations,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          
          // Saving overlay
          if (_isSaving)
            Positioned.fill(
              child: Container(
                color: Colors.black.withOpacity(0.75),
                child: const Center(
                  child: EvilSpadeLoader(
                    size: 80,
                    message: 'Saving customizations...',
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: Color(0xFFC084FC), // Glowing lavender header
        fontSize: 14,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.5,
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

class _LiarMomentPreview extends StatelessWidget {
  const _LiarMomentPreview({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 240,
      decoration: BoxDecoration(
        color: const Color(0xFF0F0B21), // Dark space blue
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF8B5CF6).withOpacity(0.1),
            blurRadius: 16,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Sparkle background paint
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: CustomPaint(
                painter: _ShatteredSparkPainter(),
              ),
            ),
          ),
          // Radial gold glow behind cards
          Center(
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFFF59E0B).withOpacity(0.35),
                    const Color(0xFFF59E0B).withOpacity(0.0),
                  ],
                ),
              ),
            ),
          ),
          // Overlapping card fan
          Positioned(
            top: 40,
            child: SizedBox(
              width: 280,
              height: 120,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Card 1: K Spade (Left tilted)
                  Transform.translate(
                    offset: const Offset(-60, 10),
                    child: Transform.rotate(
                      angle: -0.25,
                      child: const _LiarMomentCard(rank: 'K', suit: '♠', isRed: false),
                    ),
                  ),
                  // Card 2: K Heart (Center left tilted)
                  Transform.translate(
                    offset: const Offset(-20, 0),
                    child: Transform.rotate(
                      angle: -0.08,
                      child: const _LiarMomentCard(rank: 'K', suit: '♥', isRed: true),
                    ),
                  ),
                  // Card 3: K Diamond (Center right tilted)
                  Transform.translate(
                    offset: const Offset(20, 0),
                    child: Transform.rotate(
                      angle: 0.08,
                      child: const _LiarMomentCard(rank: 'K', suit: '♦', isRed: true),
                    ),
                  ),
                  // Card 4: K Club (Right tilted)
                  Transform.translate(
                    offset: const Offset(60, 10),
                    child: Transform.rotate(
                      angle: 0.25,
                      child: const _LiarMomentCard(rank: 'K', suit: '♣', isRed: false),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Text section at the bottom
          Positioned(
            bottom: 20,
            child: Column(
              children: [
                RichText(
                  text: const TextSpan(
                    children: [
                      TextSpan(
                        text: 'Zayn ',
                        style: TextStyle(
                          color: Color(0xFFC084FC), // Glowing violet
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          letterSpacing: 0.5,
                        ),
                      ),
                      TextSpan(
                        text: 'was lying!',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'He takes the pile',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LiarMomentCard extends StatelessWidget {
  final String rank;
  final String suit;
  final bool isRed;

  const _LiarMomentCard({
    Key? key,
    required this.rank,
    required this.suit,
    required this.isRed,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final color = isRed ? const Color(0xFFEF4444) : const Color(0xFF1E293B);
    return Container(
      width: 50,
      height: 75,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 8,
            offset: const Offset(2, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(4),
      child: Stack(
        children: [
          // Corner indicator
          Positioned(
            top: 0,
            left: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  rank,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: color,
                    height: 1,
                  ),
                ),
                Text(
                  suit,
                  style: TextStyle(
                    fontSize: 10,
                    color: color,
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
          // Center symbol
          Center(
            child: Text(
              suit,
              style: TextStyle(
                fontSize: 24,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShatteredSparkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFF59E0B).withOpacity(0.4)
      ..style = PaintingStyle.fill;

    final centerX = size.width / 2;
    final centerY = size.height / 2 - 20;

    final sparkOffsets = [
      const Offset(-80, -40),
      const Offset(-40, -60),
      const Offset(0, -70),
      const Offset(40, -60),
      const Offset(80, -40),
      const Offset(-90, 10),
      const Offset(90, 10),
      const Offset(-60, 40),
      const Offset(60, 40),
    ];

    for (var offset in sparkOffsets) {
      final sparkCenter = Offset(centerX + offset.dx, centerY + offset.dy);
      final path = Path();
      path.moveTo(sparkCenter.dx, sparkCenter.dy - 6);
      path.lineTo(sparkCenter.dx + 4, sparkCenter.dy);
      path.lineTo(sparkCenter.dx, sparkCenter.dy + 6);
      path.lineTo(sparkCenter.dx - 4, sparkCenter.dy);
      path.close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CustomCardDesignItem extends StatelessWidget {
  final CardSuit suit;
  final bool isSelected;
  final VoidCallback onTap;

  const _CustomCardDesignItem({
    Key? key,
    required this.suit,
    required this.isSelected,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    Color neonColor;
    String symbol;
    switch (suit) {
      case CardSuit.hearts:
        neonColor = const Color(0xFFEF4444);
        symbol = '♥';
        break;
      case CardSuit.diamonds:
        neonColor = const Color(0xFFF97316);
        symbol = '♦';
        break;
      case CardSuit.clubs:
        neonColor = const Color(0xFFA855F7);
        symbol = '♣';
        break;
      case CardSuit.spades:
        neonColor = const Color(0xFF6366F1);
        symbol = '♠';
        break;
    }

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 70,
        height: 105,
        decoration: BoxDecoration(
          color: const Color(0xFF0F0B21),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? neonColor : neonColor.withOpacity(0.25),
            width: isSelected ? 2.2 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: neonColor.withOpacity(isSelected ? 0.35 : 0.08),
              blurRadius: isSelected ? 12 : 4,
              spreadRadius: isSelected ? 1 : 0,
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
                children: [
                  Text(
                    'A',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: neonColor,
                      height: 1,
                    ),
                  ),
                  Text(
                    symbol,
                    style: TextStyle(
                      fontSize: 10,
                      color: neonColor,
                      height: 1,
                    ),
                  ),
                ],
              ),
            ),
            // Bottom-right indicator
            Positioned(
              bottom: 6,
              right: 6,
              child: RotatedBox(
                quarterTurns: 2,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'A',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: neonColor,
                        height: 1,
                      ),
                    ),
                    Text(
                      symbol,
                      style: TextStyle(
                        fontSize: 10,
                        color: neonColor,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Large center symbol
            Center(
              child: Text(
                symbol,
                style: TextStyle(
                  fontSize: 32,
                  color: neonColor.withOpacity(isSelected ? 0.8 : 0.4),
                  shadows: [
                    if (isSelected)
                      Shadow(
                        color: neonColor.withOpacity(0.8),
                        blurRadius: 10,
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
}

class _CustomEmojiItem extends StatelessWidget {
  final String emoji;
  final bool isSelected;
  final VoidCallback onTap;

  const _CustomEmojiItem({
    Key? key,
    required this.emoji,
    required this.isSelected,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: const Color(0xFF0F0B21),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.accentHighlight : Colors.white.withOpacity(0.08),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            if (isSelected)
              BoxShadow(
                color: AppColors.accentHighlight.withOpacity(0.4),
                blurRadius: 10,
              ),
          ],
        ),
        child: Center(
          child: Text(
            emoji,
            style: const TextStyle(fontSize: 22),
          ),
        ),
      ),
    );
  }
}

class _ThemeTableCard extends StatelessWidget {
  final String id;
  final String label;
  final bool isSelected;
  final bool isLocked;
  final VoidCallback onTap;

  const _ThemeTableCard({
    Key? key,
    required this.id,
    required this.label,
    required this.isSelected,
    required this.isLocked,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    BoxDecoration themeDecoration;
    switch (id) {
      case 'minimalist':
        themeDecoration = BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2E2A3A), Color(0xFF13101C)],
          ),
          borderRadius: BorderRadius.circular(16),
        );
        break;
      case 'cyber_arena':
        themeDecoration = BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0F172A), Color(0xFF1E1B4B)],
          ),
          borderRadius: BorderRadius.circular(16),
        );
        break;
      case 'zen_garden':
        themeDecoration = BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF064E3B), Color(0xFF022C22)],
          ),
          borderRadius: BorderRadius.circular(16),
        );
        break;
      case 'galaxy':
        themeDecoration = BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF3B0764), Color(0xFF090514)],
          ),
          borderRadius: BorderRadius.circular(16),
        );
        break;
      case 'dark_royal':
        themeDecoration = BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF450A0A), Color(0xFF180202)],
          ),
          borderRadius: BorderRadius.circular(16),
        );
        break;
      case 'neon_city':
      default:
        themeDecoration = BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1E1B4B), Color(0xFF581C87)],
          ),
          borderRadius: BorderRadius.circular(16),
        );
        break;
    }

    return GestureDetector(
      onTap: isLocked ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? const Color(0xFF3B82F6) : Colors.white.withOpacity(0.08),
            width: isSelected ? 2.5 : 1,
          ),
          boxShadow: [
            if (isSelected)
              BoxShadow(
                color: const Color(0xFF3B82F6).withOpacity(0.3),
                blurRadius: 12,
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              // Theme background gradient
              Positioned.fill(
                child: Container(
                  decoration: themeDecoration,
                ),
              ),
              // Procedural decorative patterns
              Positioned.fill(
                child: CustomPaint(
                  painter: _ThemePatternPainter(id),
                ),
              ),
              // Fade overlay at the bottom for readability
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height: 40,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withOpacity(0.8),
                        Colors.black.withOpacity(0.0),
                      ],
                    ),
                  ),
                ),
              ),
              // Theme Name
              Positioned(
                bottom: 10,
                left: 0,
                right: 0,
                child: Center(
                  child: Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
              // Checkmark at bottom right
              if (isSelected)
                Positioned(
                  bottom: 8,
                  right: 8,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFF3B82F6),
                    ),
                    child: const Icon(
                      Icons.check,
                      color: Colors.white,
                      size: 12,
                    ),
                  ),
                ),
              // Lock icon at bottom right
              if (isLocked)
                Positioned(
                  bottom: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.6),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      LucideIcons.lock,
                      color: Colors.white70,
                      size: 12,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemePatternPainter extends CustomPainter {
  final String themeId;
  _ThemePatternPainter(this.themeId);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    switch (themeId) {
      case 'neon_city':
        // perspective grid lines
        paint.color = const Color(0xFFEC4899).withOpacity(0.15);
        final horizonY = size.height * 0.4;
        canvas.drawLine(Offset(0, horizonY), Offset(size.width, horizonY), paint);
        for (double i = -1; i <= 2; i += 0.5) {
          canvas.drawLine(
            Offset(size.width / 2 + (i * 20), horizonY),
            Offset(size.width / 2 + (i * 80), size.height),
            paint,
          );
        }
        break;
      case 'cyber_arena':
        paint.color = const Color(0xFF06B6D4).withOpacity(0.18);
        canvas.drawCircle(Offset(size.width / 2, size.height / 2), 20, paint);
        canvas.drawCircle(Offset(size.width / 2, size.height / 2), 40, paint);
        break;
      case 'zen_garden':
        paint.color = const Color(0xFF10B981).withOpacity(0.15);
        paint.strokeWidth = 2;
        canvas.drawLine(Offset(20, 10), Offset(20, size.height - 10), paint);
        canvas.drawLine(Offset(size.width - 20, 10), Offset(size.width - 20, size.height - 10), paint);
        break;
      case 'galaxy':
        paint.color = const Color(0xFFA855F7).withOpacity(0.2);
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(size.width / 2, size.height / 2),
            width: size.width - 20,
            height: 30,
          ),
          paint,
        );
        break;
      case 'dark_royal':
        paint.color = const Color(0xFFF59E0B).withOpacity(0.15);
        final path = Path();
        path.moveTo(size.width / 2 - 15, 15);
        path.lineTo(size.width / 2 + 15, 15);
        path.lineTo(size.width / 2 + 20, 30);
        path.lineTo(size.width / 2, 45);
        path.lineTo(size.width / 2 - 20, 30);
        path.close();
        canvas.drawPath(path, paint);
        break;
      case 'minimalist':
      default:
        paint.color = Colors.white.withOpacity(0.05);
        canvas.drawRect(
          Rect.fromLTRB(8, 8, size.width - 8, size.height - 8),
          paint,
        );
        break;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
