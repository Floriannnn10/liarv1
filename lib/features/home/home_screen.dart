import 'dart:math' as math;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../app/theme.dart';
import '../../core/widgets/index.dart';
import '../../services/auth_service.dart';
import '../../services/audio_service.dart';

/// Home screen — matches the LIAR mockup with centered logo, player card,
/// gradient menu buttons, and a labeled bottom nav.
class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  int _selectedNavIndex = 0;
  late AnimationController _bgController;

  @override
  void initState() {
    super.initState();
    AudioService().playLobby();
    _bgController = AnimationController(
      duration: const Duration(seconds: 8),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _bgController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgPrimary,
      body: Stack(
        children: [
          // Animated nebula background
          Positioned.fill(child: _buildBackground()),

          // Main scrollable content
          SafeArea(
            child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: AuthService().getUserProfileStream() ?? const Stream.empty(),
              builder: (context, snapshot) {
                final userDoc = snapshot.data?.data();
                final uid = userDoc?['uid'] ?? '';
                final username = userDoc?['username'] ?? (AuthService().isGuest ? 'Guest' : 'Player');
                final level = userDoc?['level'] ?? 1;
                final xp = (userDoc?['xp'] ?? 0) as int;
                final maxXp = (userDoc?['maxXp'] ?? 100) as int;
                final coins = userDoc?['coins'] ?? 500;
                final gems = userDoc?['gems'] ?? 10;
                final xpProgress = maxXp > 0 ? (xp / maxXp).clamp(0.0, 1.0) : 0.0;

                final firstLetter = username.isNotEmpty ? username[0].toUpperCase() : 'P';

                // Check daily reward eligibility
                final lastClaim = (userDoc?['lastDailyClaimed'] as Timestamp?)?.toDate();
                final now = DateTime.now();
                bool canClaimDaily = false;
                if (!AuthService().isGuest && uid.isNotEmpty) {
                  if (lastClaim == null) {
                    canClaimDaily = true;
                  } else {
                    final lastClaimDate = DateTime(lastClaim.year, lastClaim.month, lastClaim.day);
                    final todayDate = DateTime(now.year, now.month, now.day);
                    if (todayDate.isAfter(lastClaimDate)) {
                      canClaimDaily = true;
                    }
                  }
                }

                return Column(
                  children: [
                    // Top bar: Unified Header (Avatar on left, centered logo, settings on right)
                    Container(
                      height: 96,
                      margin: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Force Stack to occupy full width to prevent overlapping
                          const SizedBox(width: double.infinity),
                          
                          // Left: Avatar button
                          Positioned(
                            left: 0,
                            child: GestureDetector(
                              onTap: () => context.go(AuthService().isGuest ? '/auth' : '/profile'),
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: AppGradients.primaryGradient,
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.accentEnd.withOpacity(0.4),
                                      blurRadius: 10,
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: AuthService().isGuest
                                      ? const Icon(
                                          LucideIcons.userCircle,
                                          color: Colors.white,
                                          size: 22,
                                        )
                                      : Text(
                                          firstLetter,
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w800,
                                              fontSize: 18),
                                        ),
                                ),
                              ),
                            ),
                          ),
                          
                          // Center: Centered Logo + Title + Subtitle stacked in a Column
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ShaderMask(
                                shaderCallback: (bounds) =>
                                    AppGradients.primaryGradient.createShader(bounds),
                                child: const Icon(
                                  LucideIcons.spade,
                                  color: Colors.white,
                                  size: 26,
                                ),
                              ),
                              const SizedBox(height: 12),
                              ShaderMask(
                                shaderCallback: (bounds) => const LinearGradient(
                                  colors: [Colors.white, Color(0xFFE0D7FF)],
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                ).createShader(bounds),
                                child: Text(
                                  'LIAR',
                                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 4,
                                        color: Colors.white,
                                      ),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'The Game of Bluff',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: AppColors.textSecondary,
                                      fontSize: 11,
                                      letterSpacing: 0.5,
                                    ),
                              ),
                            ],
                          ),

                          // Right: Settings Button
                          Positioned(
                            right: 0,
                            child: GlassIconButton(
                              icon: LucideIcons.settings,
                              size: 40,
                              onPressed: () => context.go('/settings'),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Scrollable body centered vertically
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          return SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: constraints.maxHeight - 110,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  // Player info card
                                  _buildPlayerCard(
                                    uid: uid,
                                    username: username,
                                    level: level,
                                    xpProgress: xpProgress,
                                    coins: coins,
                                    gems: gems,
                                    firstLetter: firstLetter,
                                    canClaimDaily: canClaimDaily,
                                  ),
                                  const SizedBox(height: 20),

                                  // Menu buttons
                                  _buildMenuButton(
                                    icon: LucideIcons.globe,
                                    title: 'PLAY ONLINE',
                                    subtitle: 'Play with players around the world',
                                    isActive: true,
                                    onTap: () => context.go('/matchmaking'),
                                  ),
                                  const SizedBox(height: 14),
                                  _buildMenuButton(
                                    icon: LucideIcons.swords,
                                    title: 'PLAY WITH FRIENDS',
                                    subtitle: 'Create a private room & challenge friends',
                                    isActive: true,
                                    onTap: () => context.go('/room'),
                                  ),
                                  const SizedBox(height: 14),
                                  _buildMenuButton(
                                    icon: LucideIcons.bot,
                                    title: 'PLAY VS CPU',
                                    subtitle: 'Train your bluffing skills against the CPU',
                                    isActive: true,
                                    onTap: () => context.go('/gameplay'),
                                  ),
                                  const SizedBox(height: 14),
                                  _buildMenuButton(
                                    icon: LucideIcons.trophy,
                                    title: 'TOURNAMENT',
                                    subtitle: 'Play tournaments, level up skills & earn rewards',
                                    isActive: true,
                                    onTap: () => _showTournamentDialog(context),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }
                      ),
                    ),
                  ],
                );
              }
            ),
          ),

          // Bottom nav
          _buildBottomNav(),
        ],
      ),
    );
  }

  Future<void> _claimDailyReward(BuildContext context, String uid, int currentCoins, int currentGems) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'coins': currentCoins + 150,
        'gems': currentGems + 3,
        'lastDailyClaimed': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: const Color(0xFF0F0B21).withOpacity(0.95),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: BorderSide(color: AppColors.glassBorder),
            ),
            title: Row(
              children: [
                const Icon(LucideIcons.gift, color: AppColors.gold, size: 24),
                const SizedBox(width: 10),
                Text(
                  'DAILY REWARD CLAIMED',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                ),
              ],
            ),
            content: const Text(
              'You claimed your daily reward and received:\n\n• 150 Coins 🪙\n• 3 Gems 💎\n\nCome back tomorrow for more rewards!',
              style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('AWESOME', style: TextStyle(color: AppColors.accentHighlight, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error claiming daily reward: $e')),
        );
      }
    }
  }

  // ─── Player info card ───────────────────────────────────────────────────────

  Widget _buildPlayerCard({
    required String uid,
    required String username,
    required int level,
    required double xpProgress,
    required int coins,
    required int gems,
    required String firstLetter,
    required bool canClaimDaily,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppGradients.primaryGradient,
              boxShadow: [
                BoxShadow(
                  color: AppColors.accentEnd.withOpacity(0.4),
                  blurRadius: 12,
                ),
              ],
            ),
            child: Center(
              child: Text(
                firstLetter,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 20),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Name + level + XP
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  username,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  AuthService().isGuest ? 'Register to save progress' : 'Level $level',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AuthService().isGuest
                            ? AppColors.accentHighlight
                            : AppColors.textSecondary,
                      ),
                ),
                const SizedBox(height: 6),
                // XP bar (hidden for guests)
                if (!AuthService().isGuest)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: xpProgress,
                      minHeight: 4,
                      backgroundColor: AppColors.progressTrack,
                      valueColor: AlwaysStoppedAnimation<Color>(
                          AppColors.accentHighlight),
                    ),
                  ),
                if (canClaimDaily) ...[
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () => _claimDailyReward(context, uid, coins, gems),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        gradient: AppGradients.primaryGradient,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.accentStart.withOpacity(0.35),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(LucideIcons.gift, color: Colors.white, size: 14),
                          SizedBox(width: 6),
                          Text(
                            'CLAIM DAILY REWARD',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),

          // Coins + Gems
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _buildCurrency(
                  icon: LucideIcons.coins,
                  color: AppColors.gold,
                  value: coins.toString()),
              const SizedBox(height: 6),
              _buildCurrency(
                  icon: LucideIcons.gem,
                  color: const Color(0xFF60A5FA),
                  value: gems.toString()),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCurrency(
      {required IconData icon, required Color color, required String value}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 15),
        const SizedBox(width: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    );
  }

  // ─── Menu button ────────────────────────────────────────────────────────────

  Widget _buildMenuButton({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool isActive = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          gradient: isActive ? AppGradients.primaryGradient : null,
          color: isActive ? null : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isActive
                ? Colors.transparent
                : AppColors.glassBorder,
          ),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: AppColors.accentStart.withOpacity(0.35),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ]
              : [],
        ),
        child: Row(
          children: [
            // Icon container
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isActive
                    ? Colors.white.withOpacity(0.15)
                    : AppColors.glassLight,
                border: Border.all(
                  color: isActive
                      ? Colors.white.withOpacity(0.25)
                      : AppColors.glassBorder,
                ),
              ),
              child: Center(
                child: Icon(
                  icon,
                  color: isActive ? Colors.white : AppColors.accentHighlight,
                  size: 20,
                ),
              ),
            ),
            const SizedBox(width: 14),

            // Text
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: isActive
                              ? Colors.white.withOpacity(0.75)
                              : AppColors.textSecondary,
                        ),
                  ),
                ],
              ),
            ),

            // Chevron
            Icon(
              LucideIcons.chevronRight,
              color: isActive
                  ? Colors.white.withOpacity(0.7)
                  : AppColors.textSecondary,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNav() {
    return BottomNav(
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
    );
  }

  // ─── Background ─────────────────────────────────────────────────────────────

  Widget _buildBackground() {
    return AnimatedBuilder(
      animation: _bgController,
      builder: (context, _) {
        return CustomPaint(
          painter: _NebulaBgPainter(_bgController.value),
        );
      },
    );
  }

  void _showTournamentDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0F0B21).withOpacity(0.95),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: AppColors.glassBorder),
        ),
        title: Row(
          children: [
            const Icon(LucideIcons.trophy, color: AppColors.gold, size: 24),
            const SizedBox(width: 10),
            Text(
              'TOURNAMENTS',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Join global tournaments, boost your competence rank, and earn exclusive card backs & titles!',
              style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 20),
            _buildTournamentCard(
              title: "Liar's Masters Cup",
              reward: '5,000 Coins + Gold Spade Badge',
              status: 'Starts in 1h 45m',
              participants: '124 / 256',
            ),
            const SizedBox(height: 12),
            _buildTournamentCard(
              title: "Bluffing Beginner Arena",
              reward: '1,000 Coins + Skill XP Boost',
              status: 'Registering Open',
              participants: '48 / 64',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('CLOSE', style: TextStyle(color: AppColors.accentHighlight, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildTournamentCard({
    required String title,
    required String reward,
    required String status,
    required String participants,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.accentStart.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  status,
                  style: TextStyle(color: AppColors.accentHighlight, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(LucideIcons.gift, color: AppColors.gold, size: 12),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Reward: $reward',
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(LucideIcons.users, color: Colors.white60, size: 12),
              const SizedBox(width: 4),
              Text(
                'Registered: $participants',
                style: const TextStyle(color: Colors.white60, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Paints the animated nebula background with glowing orbs and subtle curved lines.
class _NebulaBgPainter extends CustomPainter {
  final double t;
  _NebulaBgPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    // Base fill
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = AppColors.bgPrimary,
    );

    // Top-left purple orb
    final paint1 = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.accentStart.withOpacity(0.18 + 0.06 * t),
          AppColors.accentStart.withOpacity(0),
        ],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * 0.25, size.height * 0.12 + 20 * t),
        radius: size.width * 0.55,
      ));
    canvas.drawCircle(
      Offset(size.width * 0.25, size.height * 0.12 + 20 * t),
      size.width * 0.55,
      paint1,
    );

    // Bottom-right violet orb
    final paint2 = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.accentEnd.withOpacity(0.12 + 0.05 * (1 - t)),
          AppColors.accentEnd.withOpacity(0),
        ],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * 0.8, size.height * 0.75 - 15 * t),
        radius: size.width * 0.6,
      ));
    canvas.drawCircle(
      Offset(size.width * 0.8, size.height * 0.75 - 15 * t),
      size.width * 0.6,
      paint2,
    );

    // Subtle curved line (decorative arc top-right)
    final linePaint = Paint()
      ..color = AppColors.accentHighlight.withOpacity(0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final path = Path();
    path.moveTo(size.width * 0.5, -20);
    path.quadraticBezierTo(
        size.width * 1.1, size.height * 0.25, size.width * 0.7, size.height * 0.5);
    canvas.drawPath(path, linePaint);

    final path2 = Path();
    path2.moveTo(size.width * 0.3, -10);
    path2.quadraticBezierTo(
        size.width * 1.0, size.height * 0.3, size.width * 0.75, size.height * 0.6);
    canvas.drawPath(path2, linePaint..color = AppColors.accentHighlight.withOpacity(0.04));
  }

  @override
  bool shouldRepaint(_NebulaBgPainter old) => old.t != t;
}
