import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme.dart';
import '../../core/widgets/index.dart';

/// Matchmaking screen with animated radar and searching players.
class MatchmakingScreen extends StatefulWidget {
  const MatchmakingScreen({Key? key}) : super(key: key);

  @override
  State<MatchmakingScreen> createState() => _MatchmakingScreenState();
}

class _MatchmakingScreenState extends State<MatchmakingScreen>
    with TickerProviderStateMixin {
  late AnimationController _radarController;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _radarController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat();

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _radarController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final foundPlayers = [
      {'name': 'Nova', 'level': 12},
      {'name': 'Alex', 'level': 8},
      {'name': 'Zayn', 'level': 10},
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
                      Text(
                        'MATCHMAKING',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      GlassIconButton(
                        icon: LucideIcons.x,
                        size: 40,
                        onPressed: () {
                          context.go('/home');
                        },
                      ),
                    ],
                  ),
                ),
                // Radar
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildRadar(foundPlayers),
                        const SizedBox(height: 32),
                        Text(
                          'Searching for players...',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Estimated time: 00:10',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Cancel button
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: SizedBox(
                    width: double.infinity,
                    child: GlassCard(
                      child: Center(
                        child: Text(
                          'CANCEL',
                          style: Theme.of(context)
                              .textTheme
                              .labelLarge
                              ?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRadar(List<Map<String, dynamic>> players) {
    return SizedBox(
      width: 240,
      height: 240,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Animated radar rings
          RotationTransition(
            turns: _radarController,
            child: CustomPaint(
              size: const Size(240, 240),
              painter: RadarPainter(),
            ),
          ),
          // Concentric circles
          ...List.generate(
            3,
            (index) => Container(
              width: 160 - (index * 60),
              height: 160 - (index * 60),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color:
                      AppColors.accentHighlight.withOpacity(0.2 * (index + 1)),
                  width: 1,
                ),
              ),
            ),
          ),
          // Center pulsing dot
          ScaleTransition(
            scale: Tween<double>(begin: 0.8, end: 1.2)
                .animate(_pulseController),
            child: Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.accentEnd,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.accentEnd.withOpacity(0.6),
                    blurRadius: 12,
                    spreadRadius: 2,
                  ),
                ],
              ),
            ),
          ),
          // Orbiting players
          ...List.generate(
            players.length,
            (index) {
              final angle = (2 * 3.14159 / players.length) * index;
              final offset = Offset(
                80.0 * math.cos(angle + _radarController.value * 2 * 3.14159),
                80.0 * math.sin(angle + _radarController.value * 2 * 3.14159),
              );

              return Transform.translate(
                offset: offset,
                child: Avatar(
                  size: AppSizes.avatarSmall,
                  isOnline: true,
                ),
              );
            },
          ),
          // Connecting lines
          if (players.isNotEmpty)
            CustomPaint(
              size: const Size(240, 240),
              painter: RadarLinesPainter(
                playersCount: players.length,
                rotation: _radarController.value,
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
            left: -100,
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
            right: -100,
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

/// Custom painter for radar grid
class RadarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.accentHighlight.withOpacity(0.15)
      ..strokeWidth = 1;

    final center = Offset(size.width / 2, size.height / 2);

    // Draw concentric circles
    for (int i = 1; i <= 3; i++) {
      canvas.drawCircle(
        center,
        (size.width / 2) * (i / 3),
        paint,
      );
    }

    // Draw radial lines
    for (int i = 0; i < 8; i++) {
      final angle = (2 * 3.14159 / 8) * i;
      final endX = center.dx + (size.width / 2) * math.cos(angle);
      final endY = center.dy + (size.width / 2) * math.sin(angle);
      canvas.drawLine(center, Offset(endX, endY), paint);
    }
  }

  @override
  bool shouldRepaint(RadarPainter oldDelegate) => false;
}

/// Custom painter for radar connecting lines
class RadarLinesPainter extends CustomPainter {
  final int playersCount;
  final double rotation;

  RadarLinesPainter({required this.playersCount, required this.rotation});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.accentHighlight.withOpacity(0.2)
      ..strokeWidth = 1;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 * 0.33;

    for (int i = 0; i < playersCount; i++) {
      final angle = (2 * 3.14159 / playersCount) * i + rotation;
      final endX = center.dx + radius * math.cos(angle);
      final endY = center.dy + radius * math.sin(angle);
      canvas.drawLine(center, Offset(endX, endY), paint);
    }
  }

  @override
  bool shouldRepaint(RadarLinesPainter oldDelegate) =>
      oldDelegate.rotation != rotation ||
      oldDelegate.playersCount != playersCount;
}
