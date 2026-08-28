import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../app/theme.dart';
import '../../core/widgets/index.dart';
import '../../models/game_models.dart';
import '../../services/game_service.dart';
import '../../services/auth_service.dart';

/// Room/Lobby screen — create a room or join via code.
/// Once in a room, shows live player list and the host can start the game.
class RoomScreen extends StatefulWidget {
  final String? roomId; // passed after create/join
  const RoomScreen({Key? key, this.roomId}) : super(key: key);

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  final _codeController = TextEditingController();
  String? _roomId;
  bool _isLoading = false;
  bool _showJoinField = false;

  Timer? _countdownTimer;
  int _countdownSeconds = -1;
  String? _countdownRoomId;

  @override
  void initState() {
    super.initState();
    if (widget.roomId != null) {
      _roomId = widget.roomId;
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    _countdownTimer?.cancel();
    super.dispose();
  }

  String get _myUid => AuthService().currentUser?.uid ?? '';

  // ── Actions ────────────────────────────────────────────────────────────────

  Future<void> _createRoom() async {
    setState(() => _isLoading = true);
    try {
      final id = await GameService().createRoom();
      if (mounted) setState(() => _roomId = id);
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _joinRoom() async {
    final code = _codeController.text.trim();
    if (code.length != 6) {
      _showError('Enter the 6-character room code.');
      return;
    }
    setState(() => _isLoading = true);
    try {
      final id = await GameService().joinRoom(code);
      if (mounted) setState(() { _roomId = id; _showJoinField = false; });
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _startGame(GameRoom room) async {
    setState(() => _isLoading = true);
    try {
      await GameService().startGame(room.id);
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _leaveRoom(GameRoom room) async {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    _countdownSeconds = -1;
    await GameService().leaveRoom(room.id, room);
    if (mounted) setState(() => _roomId = null);
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg.replaceAll('Exception: ', '')),
      backgroundColor: AppColors.dangerStart,
    ));
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgPrimary,
      body: Stack(
        children: [
          Positioned.fill(child: _buildBackground()),
          SafeArea(
            child: _roomId == null ? _buildLobbyEntry() : _buildRoomLobby(),
          ),
        ],
      ),
    );
  }

  // ── Entry screen (create / join) ───────────────────────────────────────────

  Widget _buildLobbyEntry() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Header
          Row(
            children: [
              GlassIconButton(
                icon: LucideIcons.arrowLeft,
                size: 40,
                onPressed: () => context.go('/home'),
              ),
              const SizedBox(width: 16),
              Text('PLAY WITH FRIENDS',
                  style: Theme.of(context).textTheme.headlineSmall),
            ],
          ),
          const SizedBox(height: 60),

          // Illustration
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppGradients.primaryGradient,
              boxShadow: AppShadows.neonGlow,
            ),
            child: const Center(
              child: Icon(LucideIcons.users, color: Colors.white, size: 56),
            ),
          ),
          const SizedBox(height: 32),
          Text('Create or join a private room',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.textSecondary,
                  )),
          const SizedBox(height: 48),

          // Create button
          SizedBox(
            width: double.infinity,
            child: PrimaryButton(
              text: 'CREATE ROOM',
              isLoading: _isLoading,
              onPressed: _createRoom,
            ),
          ),
          const SizedBox(height: 16),

          // Join section
          if (_showJoinField) ...[
            GlassCard(
              child: TextField(
                controller: _codeController,
                textCapitalization: TextCapitalization.characters,
                maxLength: 6,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      letterSpacing: 4,
                    ),
                textAlign: TextAlign.center,
                decoration: InputDecoration(
                  hintText: 'ROOM CODE',
                  hintStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        letterSpacing: 4,
                      ),
                  border: InputBorder.none,
                  counterText: '',
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: PrimaryButton(
                text: 'JOIN',
                isLoading: _isLoading,
                onPressed: _joinRoom,
              ),
            ),
          ] else ...[
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => setState(() => _showJoinField = true),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.accentHighlight),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: Text('JOIN WITH CODE',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: AppColors.accentHighlight,
                        )),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Room lobby (after creation/join) ──────────────────────────────────────

  Widget _buildRoomLobby() {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('rooms')
          .doc(_roomId)
          .snapshots(),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Center(child: EvilSpadeLoader(message: 'Connecting to Lobby...'));
        }
        if (!snap.data!.exists) {
          // Room was deleted
          WidgetsBinding.instance.addPostFrameCallback((_) {
            setState(() => _roomId = null);
          });
          return const SizedBox.shrink();
        }

        final room = GameRoom.fromMap(_roomId!, snap.data!.data()!);
        final isHost = room.hostId == _myUid;

        // Navigate to gameplay if status changed to 'playing' (after a 3-second visual countdown)
        if (room.status == GameStatus.playing) {
          if (_countdownSeconds == -1 && _countdownTimer == null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              setState(() {
                _countdownRoomId = room.id;
                _countdownSeconds = 3;
                _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
                  if (mounted) {
                    setState(() {
                      if (_countdownSeconds > 1) {
                        _countdownSeconds--;
                      } else {
                        _countdownTimer?.cancel();
                        _countdownTimer = null;
                        context.go('/gameplay?roomId=$_countdownRoomId');
                      }
                    });
                  } else {
                    timer.cancel();
                  }
                });
              });
            });
          }
        }

        return Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: Row(
                children: [
                  GlassIconButton(
                    icon: LucideIcons.arrowLeft,
                    size: 40,
                    onPressed: () => _leaveRoom(room),
                  ),
                  const SizedBox(width: 16),
                  Text('ROOM LOBBY',
                      style: Theme.of(context).textTheme.headlineSmall),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Room code card
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: GlassCard(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Room Code',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: AppColors.textSecondary,
                                )),
                        const SizedBox(height: 4),
                        Text(
                          room.code,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                letterSpacing: 4,
                                color: AppColors.accentHighlight,
                              ),
                        ),
                      ],
                    ),
                    GlassIconButton(
                      icon: LucideIcons.copy,
                      size: 40,
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: room.code));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Code copied!')),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Players
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Players (${room.players.length}/6)',
                      style: Theme.of(context).textTheme.titleMedium),
                  if (!isHost)
                    Text('Waiting for host…',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            )),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                itemCount: room.players.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, i) => _buildPlayerTile(
                  room.players[i],
                  isRoomHost: room.hostId == room.players[i].uid,
                  isMe: room.players[i].uid == _myUid,
                ),
              ),
            ),

            // Start button / Countdown
            if (_countdownSeconds > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Game starts in',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                    ),
                    const SizedBox(height: 12),
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        // Rotating progress circle
                        SizedBox(
                          width: 72,
                          height: 72,
                          child: CircularProgressIndicator(
                            value: _countdownSeconds / 3.0,
                            strokeWidth: 3.5,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.accentStart,
                            ),
                            backgroundColor: AppColors.progressTrack,
                          ),
                        ),
                        // Outer glowing circle
                        Container(
                          width: 84,
                          height: 84,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.accentEnd.withOpacity(0.25),
                              width: 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.accentStart.withOpacity(0.15),
                                blurRadius: 12,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                        ),
                        // Count text
                        Text(
                          '$_countdownSeconds',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              )
            else if (isHost)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
                child: SizedBox(
                  width: double.infinity,
                  child: PrimaryButton(
                    text: room.players.length >= 2
                        ? 'START GAME'
                        : 'WAITING FOR PLAYERS…',
                    isLoading: _isLoading,
                    onPressed: room.players.length >= 2
                        ? () => _startGame(room)
                        : null,
                  ),
                ),
              )
            else
              const SizedBox(height: 32),
          ],
        );
      },
    );
  }

  Widget _buildPlayerTile(GamePlayer player,
      {required bool isRoomHost, required bool isMe}) {
    return GlassCard(
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppGradients.primaryGradient,
            ),
            child: Center(
              child: Text(
                player.avatarUrl.isNotEmpty
                    ? player.avatarUrl
                    : (player.username.isNotEmpty
                            ? player.username[0]
                            : '?')
                        .toUpperCase(),
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: player.avatarUrl.isNotEmpty ? 20 : 18,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              player.username + (isMe ? ' (you)' : ''),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          if (isRoomHost)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.gold.withOpacity(0.15),
                border: Border.all(color: AppColors.gold),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text('HOST',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.gold,
                      )),
            )
          else
            const Icon(LucideIcons.check, color: AppColors.success, size: 20),
        ],
      ),
    );
  }

  Widget _buildBackground() {
    return Container(
      color: AppColors.bgPrimary,
      child: Stack(
        children: [
          Positioned(
            top: -50,
            right: -80,
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  AppColors.accentStart.withOpacity(0.1),
                  AppColors.accentStart.withOpacity(0),
                ]),
              ),
            ),
          ),
          Positioned(
            bottom: -100,
            left: -80,
            child: Container(
              width: 350,
              height: 350,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  AppColors.accentEnd.withOpacity(0.08),
                  AppColors.accentEnd.withOpacity(0),
                ]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
