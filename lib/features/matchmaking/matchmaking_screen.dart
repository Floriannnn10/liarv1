import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme.dart';
import '../../core/widgets/index.dart';
import '../../models/game_models.dart';
import '../../services/game_service.dart';
import '../../services/auth_service.dart';

/// Matchmaking screen with animated radar, searching players, and real-time lobby.
class MatchmakingScreen extends StatefulWidget {
  const MatchmakingScreen({Key? key}) : super(key: key);

  @override
  State<MatchmakingScreen> createState() => _MatchmakingScreenState();
}

class _MatchmakingScreenState extends State<MatchmakingScreen>
    with TickerProviderStateMixin {
  late AnimationController _radarController;
  late AnimationController _pulseController;

  String? _roomId;
  GameRoom? _currentRoom;
  List<GamePlayer> _players = [];
  StreamSubscription? _roomSub;
  
  bool _isStarting = false;
  int _countdown = 5;
  Timer? _countdownTimer;
  String _statusMessage = 'Searching for players...';

  @override
  void initState() {
    super.initState();
    _radarController = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    )..repeat();

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();

    // Start matchmaking search/create
    _startMatchmaking();
  }

  @override
  void dispose() {
    _roomSub?.cancel();
    _countdownTimer?.cancel();
    _radarController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  String get _myUid => AuthService().currentUser?.uid ?? '';

  Future<void> _startMatchmaking() async {
    try {
      final roomId = await GameService().findOrCreateMatchmakingRoom();
      if (!mounted) return;

      setState(() {
        _roomId = roomId;
      });

      // Listen to room state in real-time
      _roomSub = GameService().roomStream(roomId).listen((room) {
        if (!mounted) return;

        setState(() {
          _currentRoom = room;
          _players = room.players;
        });

        // Redirect to gameplay if game starts
        if (room.status == GameStatus.playing) {
          _cleanupAndNavigate(room.id);
        }

        // If I am the host, control the matchmaking start
        if (room.hostId == _myUid) {
          if (room.players.length >= 2) {
            if (!_isStarting) {
              _startCountdown();
            }
          } else {
            if (_isStarting) {
              _cancelCountdown();
            }
          }
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Matchmaking error: $e'),
          backgroundColor: AppColors.dangerStart,
        ));
        context.go('/home');
      }
    }
  }

  void _startCountdown() {
    setState(() {
      _isStarting = true;
      _countdown = 5;
      _statusMessage = 'Match starting in $_countdown...';
    });

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (!mounted) return;
      
      setState(() {
        if (_countdown > 1) {
          _countdown--;
          _statusMessage = 'Match starting in $_countdown...';
        } else {
          _countdownTimer?.cancel();
          _statusMessage = 'Starting match...';
          _triggerGameStart();
        }
      });
    });
  }

  void _cancelCountdown() {
    _countdownTimer?.cancel();
    setState(() {
      _isStarting = false;
      _countdown = 5;
      _statusMessage = 'Searching for players...';
    });
  }

  Future<void> _triggerGameStart() async {
    if (_roomId == null) return;
    try {
      await GameService().startGame(_roomId!);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Failed to start match: $e'),
          backgroundColor: AppColors.dangerStart,
        ));
        _cancelCountdown();
      }
    }
  }

  void _cleanupAndNavigate(String roomId) {
    _roomSub?.cancel();
    _countdownTimer?.cancel();
    context.go('/gameplay?roomId=$roomId');
  }

  Future<void> _cancelMatchmaking() async {
    _roomSub?.cancel();
    _countdownTimer?.cancel();
    
    if (_roomId != null && _currentRoom != null) {
      try {
        await GameService().leaveRoom(_roomId!, _currentRoom!);
      } catch (_) {}
    }
    
    if (mounted) {
      context.go('/home');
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
                        onPressed: _cancelMatchmaking,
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
                        _buildRadar(_players),
                        const SizedBox(height: 40),
                        Text(
                          _statusMessage,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _players.isEmpty
                              ? 'Entering queue...'
                              : 'Players found: ${_players.length}/4',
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
                    child: GestureDetector(
                      onTap: _cancelMatchmaking,
                      child: GlassCard(
                        child: Center(
                          child: Text(
                            'CANCEL MATCHMAKING',
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(
                                  color: AppColors.dangerStart,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1,
                                ),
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

  Widget _buildRadar(List<GamePlayer> players) {
    return SizedBox(
      width: 260,
      height: 260,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Animated radar rings
          RotationTransition(
            turns: _radarController,
            child: CustomPaint(
              size: const Size(260, 260),
              painter: RadarPainter(),
            ),
          ),
          // Concentric circles
          ...List.generate(
            3,
            (index) => Container(
              width: 180 - (index * 60),
              height: 180 - (index * 60),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color:
                      AppColors.accentHighlight.withOpacity(0.15 * (index + 1)),
                  width: 1,
                ),
              ),
            ),
          ),
          // Center pulsing dot
          ScaleTransition(
            scale: Tween<double>(begin: 0.85, end: 1.15)
                .animate(_pulseController),
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.accentHighlight,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.accentHighlight.withOpacity(0.6),
                    blurRadius: 16,
                    spreadRadius: 3,
                  ),
                ],
              ),
            ),
          ),
          // Orbiting players with custom avatars
          ...List.generate(
            players.length,
            (index) {
              final player = players[index];
              final angle = (2 * 3.14159 / math.max(1, players.length)) * index;
              // Radar sweep rotation offset
              final currentRotation = _radarController.value * 2 * 3.14159;
              final offset = Offset(
                95.0 * math.cos(angle + currentRotation),
                95.0 * math.sin(angle + currentRotation),
              );

              final isMe = player.uid == _myUid;
              final initial = player.username.isNotEmpty ? player.username[0].toUpperCase() : '?';
              final displayChar = player.avatarUrl.isNotEmpty ? player.avatarUrl : initial;

              return Transform.translate(
                offset: offset,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: isMe ? AppGradients.primaryGradient : null,
                    color: isMe ? null : AppColors.surface,
                    border: Border.all(
                      color: isMe
                          ? AppColors.accentHighlight
                          : AppColors.glassBorder,
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.accentStart.withOpacity(0.4),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      displayChar,
                      style: TextStyle(
                        fontSize: player.avatarUrl.isNotEmpty ? 20 : 16,
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          // Connecting lines
          if (players.isNotEmpty)
            CustomPaint(
              size: const Size(260, 260),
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
                    AppColors.accentStart.withOpacity(0.12),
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
    final radius = size.width / 2 * 0.73;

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
