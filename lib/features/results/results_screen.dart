import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../app/theme.dart';
import '../../core/widgets/index.dart';
import '../../services/auth_service.dart';

/// Results screen showing victory/defeat and rewards.
class ResultsScreen extends StatefulWidget {
  final bool isVictory;

  const ResultsScreen({
    Key? key,
    this.isVictory = true,
  }) : super(key: key);

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen>
    with TickerProviderStateMixin {
  late AnimationController _popController;
  bool _hasAwarded = false;

  @override
  void initState() {
    super.initState();
    _popController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    )..forward();
    _applyMatchRewards();
  }

  Future<void> _applyMatchRewards() async {
    if (_hasAwarded) return;
    _hasAwarded = true;

    final user = AuthService().currentUser;
    if (user == null) return;

    try {
      final userRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
      final doc = await userRef.get();
      if (!doc.exists) return;

      final data = doc.data() ?? {};
      final currentCoins = (data['coins'] as num?)?.toInt() ?? 500;
      final currentGems = (data['gems'] as num?)?.toInt() ?? 10;
      final currentXp = (data['xp'] as num?)?.toInt() ?? 0;
      final currentLevel = (data['level'] as num?)?.toInt() ?? 1;
      final maxXp = (data['maxXp'] as num?)?.toInt() ?? 100;

      final addCoins = widget.isVictory ? 250 : 50;
      final addGems = widget.isVictory ? 15 : 2;
      final addXp = widget.isVictory ? 50 : 15;

      int newXp = currentXp + addXp;
      int newLevel = currentLevel;
      int newMaxXp = maxXp;

      if (newXp >= newMaxXp) {
        newLevel += 1;
        newXp -= newMaxXp;
        newMaxXp = (newMaxXp * 1.5).round();
      }

      await userRef.update({
        'coins': currentCoins + addCoins,
        'gems': currentGems + addGems,
        'xp': newXp,
        'level': newLevel,
        'maxXp': newMaxXp,
        'gamesPlayed': FieldValue.increment(1),
        'wins': widget.isVictory ? FieldValue.increment(1) : FieldValue.increment(0),
        'losses': widget.isVictory ? FieldValue.increment(0) : FieldValue.increment(1),
      });
    } catch (e) {
      debugPrint('Error applying match rewards: $e');
    }
  }

  @override
  void dispose() {
    _popController.dispose();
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
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Victory/Defeat title with animation
                ScaleTransition(
                  scale: Tween(begin: 0.5, end: 1.0).animate(
                    CurvedAnimation(
                      parent: _popController,
                      curve: Curves.elasticOut,
                    ),
                  ),
                  child: ShaderMask(
                    shaderCallback: (bounds) {
                      return (widget.isVictory
                              ? AppGradients.primaryGradient
                              : AppGradients.dangerGradient)
                          .createShader(bounds);
                    },
                    child: Text(
                      widget.isVictory ? 'VICTORY!' : 'DEFEAT',
                      style:
                          Theme.of(context).textTheme.displayLarge?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                letterSpacing: 2,
                              ),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                // Rank change
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    border: Border.all(
                      color: AppColors.accentHighlight.withOpacity(0.5),
                    ),
                    borderRadius: BorderRadius.circular(AppRadii.large),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Rank Change',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '#42',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                          ),
                          const SizedBox(width: 16),
                          Icon(
                            LucideIcons.arrowUp,
                            color: AppColors.success,
                            size: 24,
                          ),
                          const SizedBox(width: 16),
                          Text(
                            '#38',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  color: AppColors.accentEnd,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                // Rewards section
                Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      'Rewards',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildRewardCard(
                          icon: LucideIcons.coins,
                          value: '+250',
                          color: AppColors.gold,
                        ),
                        _buildRewardCard(
                          icon: LucideIcons.gem,
                          value: '+15',
                          color: AppColors.accentEnd,
                        ),
                        _buildRewardCard(
                          icon: LucideIcons.star,
                          value: '+50 XP',
                          color: AppColors.success,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 48),
              ],
            ),
          ),
          // Action buttons at bottom
          Positioned(
            bottom: 48,
            left: 24,
            right: 24,
            child: Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    text: 'HOME',
                    onPressed: () {
                      context.go('/home');
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: PrimaryButton(
                    text: 'REMATCH',
                    onPressed: () {
                      context.go('/matchmaking');
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRewardCard({
    required IconData icon,
    required String value,
    required Color color,
  }) {
    return ScaleTransition(
      scale: Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: _popController,
          curve: Curves.elasticOut,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withOpacity(0.2),
              border: Border.all(color: color.withOpacity(0.5)),
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.4),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Icon(
              icon,
              color: color,
              size: 32,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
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
            top: -100,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.accentStart.withOpacity(0.1),
                    AppColors.accentStart.withOpacity(0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -150,
            left: -100,
            child: Container(
              width: 400,
              height: 400,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.accentEnd.withOpacity(0.08),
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
