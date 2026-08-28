import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../app/theme.dart';
import '../../core/widgets/index.dart';
import '../../services/auth_service.dart';

/// Leaderboard screen with live Firestore queries sorted by wins.
class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({Key? key}) : super(key: key);

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final int _selectedNavIndex = 3; // Associated with Profile tab

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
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
                // Header with back button
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GlassIconButton(
                        icon: LucideIcons.arrowLeft,
                        size: 40,
                        onPressed: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go('/profile');
                          }
                        },
                      ),
                      Text(
                        'LEADERBOARD',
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
                      labelPadding: const EdgeInsets.all(12),
                      tabs: const [
                        Text('GLOBAL'),
                        Text('FRIENDS'),
                        Text('WEEKLY'),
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
                      // GLOBAL
                      _buildLiveLeaderboard(),
                      // FRIENDS (fallback to Global for simplicity or query friends)
                      _buildLiveLeaderboard(),
                      // WEEKLY
                      _buildLiveLeaderboard(),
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

  Widget _buildLiveLeaderboard() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .orderBy('wins', descending: true)
          .limit(20)
          .snapshots(),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snap.data!.docs;
        if (docs.isEmpty) {
          return const Center(
            child: Text(
              'No rankings available yet.',
              style: TextStyle(color: Colors.white70),
            ),
          );
        }

        final List<Map<String, dynamic>> players = docs.map((d) => d.data()).toList();
        return _buildLeaderboardContent(players);
      },
    );
  }

  Widget _buildLeaderboardContent(List<Map<String, dynamic>> players) {
    // Pad players with empty slots if less than 3
    final displayPlayers = List<Map<String, dynamic>>.from(players);
    while (displayPlayers.length < 3) {
      displayPlayers.add({
        'username': 'Empty Slot',
        'wins': 0,
        'uid': '',
      });
    }

    final first = displayPlayers[0];
    final second = displayPlayers[1];
    final third = displayPlayers[2];

    final others = displayPlayers.length > 3 ? displayPlayers.sublist(3) : <Map<String, dynamic>>[];

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          // Top 3 podium
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // 2nd place
              Column(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.surface,
                      border: Border.all(
                        color: AppColors.rarityRare,
                        width: 2,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        second['username'].isNotEmpty ? second['username'][0].toUpperCase() : '?',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: 75,
                    child: Text(
                      second['username'],
                      style: Theme.of(context).textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: Alignment.center as TextAlign?,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    height: 40,
                    width: 80,
                    decoration: BoxDecoration(
                      color: AppColors.rarityRare.withOpacity(0.1),
                      border: Border.all(color: AppColors.rarityRare),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(
                        '${second['wins']} W',
                        style: Theme.of(context)
                            .textTheme
                            .labelSmall
                            ?.copyWith(color: AppColors.rarityRare, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
              // 1st place
              Column(
                children: [
                  Stack(
                    alignment: Alignment.topRight,
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [AppColors.goldGlow, AppColors.gold],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.gold.withOpacity(0.6),
                              blurRadius: 16,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            first['username'].isNotEmpty ? first['username'][0].toUpperCase() : '?',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 22,
                            ),
                          ),
                        ),
                      ),
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.dangerStart,
                          border: Border.all(
                            color: AppColors.bgPrimary,
                            width: 2,
                          ),
                        ),
                        child: const Center(
                          child: Text(
                            '1',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: 85,
                    child: Text(
                      first['username'],
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: Alignment.center as TextAlign?,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    height: 50,
                    width: 90,
                    decoration: BoxDecoration(
                      gradient: AppGradients.goldGradient,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.gold.withOpacity(0.4),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        '${first['wins']} W',
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                  ),
                ],
              ),
              // 3rd place
              Column(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.surface,
                      border: Border.all(
                        color: AppColors.rarityEpic,
                        width: 2,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        third['username'].isNotEmpty ? third['username'][0].toUpperCase() : '?',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: 75,
                    child: Text(
                      third['username'],
                      style: Theme.of(context).textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: Alignment.center as TextAlign?,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    height: 40,
                    width: 80,
                    decoration: BoxDecoration(
                      color: AppColors.rarityEpic.withOpacity(0.1),
                      border: Border.all(color: AppColors.rarityEpic),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(
                        '${third['wins']} W',
                        style: Theme.of(context)
                            .textTheme
                            .labelSmall
                            ?.copyWith(color: AppColors.rarityEpic, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 32),
          // Other players list
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: others.length,
            itemBuilder: (context, idx) {
              final player = others[idx];
              final String username = player['username'] ?? 'Player';
              final int wins = player['wins'] as int? ?? 0;
              final String uid = player['uid'] ?? '';
              final int rank = idx + 4;
              final isMe = uid == AuthService().currentUser?.uid;

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: isMe
                      ? AppColors.accentStart.withOpacity(0.15)
                      : Colors.transparent,
                  border: Border.all(
                    color: isMe
                        ? AppColors.accentHighlight.withOpacity(0.5)
                        : Colors.transparent,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.surface,
                          border: Border.all(
                            color: AppColors.accentHighlight.withOpacity(0.3),
                          ),
                        ),
                        child: Center(
                          child: Text(
                            '$rank',
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: AppColors.textSecondary,
                                  fontSize: 10,
                                ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          username,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                fontWeight: isMe ? FontWeight.w700 : FontWeight.w500,
                                color: isMe ? AppColors.accentEnd : AppColors.textPrimary,
                              ),
                        ),
                      ),
                      Text(
                        '$wins Wins',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 80),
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
