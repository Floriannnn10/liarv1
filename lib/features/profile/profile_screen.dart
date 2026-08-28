import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../app/theme.dart';
import '../../core/widgets/index.dart';
import '../../services/audio_service.dart';
import '../../services/auth_service.dart';
import '../../core/widgets/edit_profile_dialog.dart';

/// Profile screen showing player stats, badges, and achievements.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _selectedNavIndex = 3;

  @override
  void initState() {
    super.initState();
    AudioService().playLobby();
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
            child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: AuthService().getUserProfileStream() ?? const Stream.empty(),
              builder: (context, snapshot) {
                final userDoc = snapshot.data?.data();
                final username = userDoc?['username'] ?? (AuthService().isGuest ? 'Guest' : 'Player');
                final level = userDoc?['level'] ?? 1;
                final xp = (userDoc?['xp'] ?? 0) as int;
                final maxXp = (userDoc?['maxXp'] ?? 100) as int;
                final coins = userDoc?['coins'] ?? 500;
                final gems = userDoc?['gems'] ?? 10;

                final gamesPlayed = userDoc?['gamesPlayed'] ?? 0;
                final wins = userDoc?['wins'] ?? 0;
                final winRate = gamesPlayed > 0 ? (wins / gamesPlayed * 100).round() : 0;

                final avatarUrl = userDoc?['avatarUrl'] ?? '';
                final firstLetter = username.isNotEmpty ? username[0].toUpperCase() : 'P';
                final xpProgress = maxXp > 0 ? (xp / maxXp).clamp(0.0, 1.0) : 0.0;

                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 100),
                  child: Column(
                    children: [
                      // Header with back button and settings
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          GlassIconButton(
                            icon: LucideIcons.arrowLeft,
                            size: 40,
                            onPressed: () {
                              context.go('/home');
                            },
                          ),
                          Text(
                            'PROFILE',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          Row(
                            children: [
                              GlassIconButton(
                                icon: LucideIcons.trophy,
                                size: 40,
                                onPressed: () {
                                  context.go('/leaderboard');
                                },
                              ),
                              const SizedBox(width: 8),
                              GlassIconButton(
                                icon: LucideIcons.settings,
                                size: 40,
                                onPressed: () {
                                  context.go('/settings');
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),
                      // Profile photo and edit
                      GestureDetector(
                        onTap: () {
                          showEditProfileDialog(
                            context: context,
                            currentUsername: username,
                            currentAvatar: avatarUrl.isNotEmpty ? avatarUrl : '🥷',
                          );
                        },
                        child: Stack(
                          alignment: Alignment.bottomRight,
                          children: [
                            Avatar(
                              size: AppSizes.avatarXLarge,
                              isOnline: true,
                              showGradientRing: true,
                              imagePath: null,
                              initials: avatarUrl.isNotEmpty ? avatarUrl : firstLetter,
                            ),
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: AppGradients.primaryGradient,
                                boxShadow: AppShadows.neonGlow,
                              ),
                              child: Icon(
                                LucideIcons.edit,
                                color: AppColors.textPrimary,
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Name
                      Text(
                        username,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 24),
                      // Level and XP
                      GlassCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      LucideIcons.star,
                                      color: AppColors.gold,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Level $level',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ],
                                ),
                                Text(
                                  '$xp/$maxXp XP',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            ProgressBar(
                              value: xpProgress,
                              height: 8,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      // Stats row
                      Row(
                        children: [
                          Expanded(
                            child: GlassCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Games',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: AppColors.textSecondary,
                                        ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    gamesPlayed.toString(),
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall
                                        ?.copyWith(
                                          fontWeight: FontWeight.w900,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: GlassCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Wins',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: AppColors.textSecondary,
                                        ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    wins.toString(),
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall
                                        ?.copyWith(
                                          fontWeight: FontWeight.w900,
                                          color: AppColors.success,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: GlassCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Win Rate',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: AppColors.textSecondary,
                                        ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '$winRate%',
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall
                                        ?.copyWith(
                                          fontWeight: FontWeight.w900,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                  const SizedBox(height: 24),
                  // Badges section
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Badges',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 16,
                        runSpacing: 16,
                        children: [
                          BadgeCircle(
                            icon: LucideIcons.star,
                            backgroundColor: AppColors.accentEnd,
                          ),
                          BadgeCircle(
                            icon: LucideIcons.crown,
                            backgroundColor: AppColors.gold,
                          ),
                          BadgeCircle(
                            icon: LucideIcons.trophy,
                            backgroundColor: AppColors.cyan,
                          ),
                          BadgeCircle(
                            icon: LucideIcons.flame,
                            backgroundColor: AppColors.dangerStart,
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  // Recent achievements section
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Recent Achievements',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 16),
                      _buildAchievementCard(
                        icon: LucideIcons.zap,
                        title: 'Bluff Master',
                        description:
                            'Win a game after being called LIAR 3 times',
                        color: AppColors.gold,
                      ),
                      const SizedBox(height: 12),
                      _buildAchievementCard(
                        icon: LucideIcons.layers,
                        title: 'Pile Collector',
                        description: 'Win a pile with more than 30 cards',
                        color: AppColors.cyan,
                      ),
                      const SizedBox(height: 12),
                      _buildAchievementCard(
                        icon: LucideIcons.users,
                        title: 'Social Butterfly',
                        description: 'Play with 10 different players',
                        color: AppColors.accentEnd,
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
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

  Widget _buildAchievementCard({
    required IconData icon,
    required String title,
    required String description,
    required Color color,
  }) {
    return GlassCard(
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withOpacity(0.2),
              border: Border.all(color: color.withOpacity(0.5)),
            ),
            child: Center(
              child: Icon(
                icon,
                color: color,
                size: 24,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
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
