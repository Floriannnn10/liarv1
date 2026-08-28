import 'dart:math' as math;
import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme.dart';
import '../../core/widgets/index.dart';
import '../../models/game_models.dart';
import '../../services/game_service.dart';
import '../../services/auth_service.dart';
import '../../services/audio_service.dart';

class GameplayScreen extends StatefulWidget {
  final String? roomId;
  const GameplayScreen({Key? key, this.roomId}) : super(key: key);

  @override
  State<GameplayScreen> createState() => _GameplayScreenState();
}

class _GameplayScreenState extends State<GameplayScreen>
    with TickerProviderStateMixin {
  late AnimationController _glowController;
  final Set<int> _selectedIndices = {};
  CardRank _claimedRank = CardRank.ace;
  bool _isActing = false;

  String get _myUid => AuthService().currentUser?.uid ?? '';
  String get _username => AuthService().currentUser?.displayName ?? 'Player';

  bool _isComputerThinking = false;
  Timer? _turnTimer;
  int _turnSeconds = 30;
  String _lastTurnUid = '';
  bool _isPaused = false;
  int? _lastShownChallengeTimestamp;

  @override
  void initState() {
    super.initState();
    AudioService().playGameplay();
    _glowController = AnimationController(
      duration: const Duration(milliseconds: 1400),
      vsync: this,
    )..repeat(reverse: true);

    if (widget.roomId == null) {
      _startComputerGame();
    }
  }

  @override
  void dispose() {
    _glowController.dispose();
    _turnTimer?.cancel();
    super.dispose();
  }

  Future<void> _startComputerGame() async {
    try {
      final roomId = await GameService().createComputerRoom();
      if (mounted) {
        context.go('/gameplay?roomId=$roomId');
      }
    } catch (e) {
      _showError('Failed to start computer game: $e');
      if (mounted) {
        context.go('/home');
      }
    }
  }

  void _startTimer(GameRoom room) {
    if (room.currentTurnUid != _lastTurnUid) {
      _lastTurnUid = room.currentTurnUid;
      _turnSeconds = 30;
      _turnTimer?.cancel();
      _turnTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) return;
        if (_isPaused) return;
        setState(() {
          if (_turnSeconds > 0) {
            _turnSeconds--;
          } else {
            _turnTimer?.cancel();
            if (room.currentTurnUid == _myUid && !_isActing) {
              _pass(room);
            }
          }
        });
      });
    }
  }

  void _checkAndRunComputerTurn(GameRoom room) {
    if (room.status != GameStatus.playing) return;
    if (_isPaused) return;
    final currentTurnUid = room.currentTurnUid;
    final isComputerTurn = currentTurnUid.startsWith('computer_');
    final isHost = room.hostId == _myUid;

    if (isComputerTurn && isHost && !_isComputerThinking) {
      _isComputerThinking = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _runComputerTurn(room, currentTurnUid);
      });
    }
  }

  Future<void> _runComputerTurn(GameRoom room, String botUid) async {
    try {
      await Future.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;

      final botHand = await GameService().getPlayerHand(room.id, botUid);
      if (botHand.isEmpty) {
        _isComputerThinking = false;
        return;
      }

      final botPlayer = room.players.firstWhere((p) => p.uid == botUid);
      final hasLastPlay = room.lastPlay != null;
      bool shouldCallLiar = false;

      if (hasLastPlay) {
        final lastPlay = room.lastPlay!;
        final claimedRank = lastPlay.claimedRank;
        final count = lastPlay.count;

        final matchingInHand = botHand.where((c) => c.rank.index2 == claimedRank.index2).length;

        double liarProb = 0.12;
        if (matchingInHand + count > 4) {
          shouldCallLiar = true;
        } else {
          liarProb += 0.20 * count;
          liarProb += 0.10 * matchingInHand;
          if (room.pileCount > 8) {
            liarProb += 0.15;
          }
          shouldCallLiar = math.Random().nextDouble() < liarProb;
        }
      }

      if (shouldCallLiar) {
        await GameService().callLiar(
          roomId: room.id,
          room: room,
          actingUid: botUid,
          actingUsername: botPlayer.username,
        );
      } else {
        CardRank startRank = room.currentRank;
        if (!hasLastPlay) {
          final counts = <CardRank, int>{};
          for (final c in botHand) {
            counts[c.rank] = (counts[c.rank] ?? 0) + 1;
          }
          CardRank bestRank = CardRank.ace;
          int maxCount = -1;
          counts.forEach((rank, count) {
            if (count > maxCount) {
              maxCount = count;
              bestRank = rank;
            }
          });
          startRank = bestRank;
        }
        final currentRank = startRank;
        final matchingCards = botHand.where((c) => c.rank.index2 == currentRank.index2).toList();

        if (matchingCards.isNotEmpty) {
          final rngVal = math.Random().nextDouble();
          if (rngVal < 0.85) {
            final playCount = math.Random().nextInt(matchingCards.length) + 1;
            final cardsToPlay = matchingCards.take(playCount).toList();
            await GameService().playCards(
              roomId: room.id,
              room: room,
              selectedCards: cardsToPlay,
              claimedRank: currentRank,
              actingUid: botUid,
              actingUsername: botPlayer.username,
            );
          } else if (rngVal < 0.95 && hasLastPlay) {
            await GameService().pass(
              roomId: room.id,
              room: room,
              actingUid: botUid,
              actingUsername: botPlayer.username,
            );
          } else {
            final nonMatching = botHand.where((c) => c.rank.index2 != currentRank.index2).toList();
            if (nonMatching.isNotEmpty) {
              final playCount = math.min(nonMatching.length, math.Random().nextInt(2) + 1);
              nonMatching.shuffle();
              final cardsToPlay = nonMatching.take(playCount).toList();
              await GameService().playCards(
                roomId: room.id,
                room: room,
                selectedCards: cardsToPlay,
                claimedRank: currentRank,
                actingUid: botUid,
                actingUsername: botPlayer.username,
              );
            } else {
              await GameService().playCards(
                roomId: room.id,
                room: room,
                selectedCards: matchingCards,
                claimedRank: currentRank,
                actingUid: botUid,
                actingUsername: botPlayer.username,
              );
            }
          }
        } else {
          if (hasLastPlay && math.Random().nextDouble() < 0.30) {
            await GameService().pass(
              roomId: room.id,
              room: room,
              actingUid: botUid,
              actingUsername: botPlayer.username,
            );
          } else {
            final playCount = math.min(botHand.length, math.Random().nextInt(2) + 1);
            final tempHand = List<GameCard>.from(botHand)..shuffle();
            final cardsToPlay = tempHand.take(playCount).toList();
            await GameService().playCards(
              roomId: room.id,
              room: room,
              selectedCards: cardsToPlay,
              claimedRank: currentRank,
              actingUid: botUid,
              actingUsername: botPlayer.username,
            );
          }
        }
      }
    } catch (e) {
      debugPrint('Error running computer turn: $e');
    } finally {
      _isComputerThinking = false;
    }
  }

  // ── Actions ────────────────────────────────────────────────────────────────

  Future<void> _playCards(GameRoom room, List<GameCard> myHand, {CardRank? forcedRank}) async {
    if (_selectedIndices.isEmpty) { _showError('Select at least 1 card.'); return; }
    if (_selectedIndices.length > 4) { _showError('You can play at most 4 cards.'); return; }
    setState(() => _isActing = true);
    try {
      final rankToPlay = forcedRank ?? _claimedRank;
      await GameService().playCards(
        roomId: room.id,
        room: room,
        selectedCards: _selectedIndices.map((i) => myHand[i]).toList(),
        claimedRank: rankToPlay,
      );
      setState(() { _selectedIndices.clear(); });
    } catch (e) { _showError(e.toString()); }
    finally { if (mounted) setState(() => _isActing = false); }
  }

  Future<void> _callLiar(GameRoom room) async {
    setState(() => _isActing = true);
    try { await GameService().callLiar(roomId: room.id, room: room); }
    catch (e) { _showError(e.toString()); }
    finally { if (mounted) setState(() => _isActing = false); }
  }

  Future<void> _pass(GameRoom room) async {
    setState(() => _isActing = true);
    try { await GameService().pass(roomId: room.id, room: room); }
    catch (e) { _showError(e.toString()); }
    finally { if (mounted) setState(() => _isActing = false); }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg.replaceAll('Exception: ', '')),
      backgroundColor: AppColors.dangerStart,
    ));
  }

  void _decrementSelection() {
    if (_selectedIndices.isNotEmpty) {
      setState(() {
        _selectedIndices.remove(_selectedIndices.last);
      });
    }
  }

  void _incrementSelection(int totalCards) {
    if (_selectedIndices.length >= 4) {
      _showError('You can play at most 4 cards.');
      return;
    }
    for (int i = 0; i < totalCards; i++) {
      if (!_selectedIndices.contains(i)) {
        setState(() {
          _selectedIndices.add(i);
        });
        break;
      }
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (widget.roomId == null) return _buildLoading();

    return StreamBuilder<GameRoom>(
      stream: GameService().roomStream(widget.roomId!),
      builder: (context, snap) {
        if (!snap.hasData) return _buildLoading();
        final room = snap.data!;
        
        _checkAndRunComputerTurn(room);
        _startTimer(room);

        if (room.status == GameStatus.finished) return _buildGameOver(room);

        return StreamBuilder<List<GameCard>>(
          stream: GameService().myHandStream(widget.roomId!),
          builder: (context, handSnap) {
            return _buildGame(room, handSnap.data ?? []);
          },
        );
      },
    );
  }

  // ── Game UI ────────────────────────────────────────────────────────────────

  Widget _buildGame(GameRoom room, List<GameCard> myHand) {
    final isMyTurn = room.currentTurnUid == _myUid;
    final canChallenge = isMyTurn && room.lastPlay != null && room.lastPlay!.uid != _myUid;
    
    // Sort opponents clockwise starting from the player after the user
    final myIndex = room.players.indexWhere((p) => p.uid == _myUid);
    final opponents = <GamePlayer>[];
    if (myIndex != -1) {
      for (int i = 1; i < room.players.length; i++) {
        final idx = (myIndex + i) % room.players.length;
        opponents.add(room.players[idx]);
      }
    } else {
      opponents.addAll(room.players.where((p) => p.uid != _myUid));
    }

    return Scaffold(
      backgroundColor: const Color(0xFF070417),
      body: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: _buildBg()),
          
          Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                _orbitLine(260),
                _orbitLine(370),
                _orbitLine(480),
              ],
            ),
          ),

          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 16,
            right: 16,
            child: _buildHeader(room),
          ),

          ...List.generate(opponents.length, (idx) {
            final opponent = opponents[idx];
            final alignments = _getOpponentAlignments(opponents.length);
            final align = alignments[idx % alignments.length];
            final isOpponentTurn = room.currentTurnUid == opponent.uid;
            
            double cardRotationDir = 0.0;
            if (align.x < -0.1) cardRotationDir = -1.0;
            if (align.x > 0.1) cardRotationDir = 1.0;

            return Align(
              alignment: align,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Transform.translate(
                        offset: const Offset(0, -10),
                        child: _buildMiniCardFan(opponent.cardCount, cardRotationDir),
                      ),
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isOpponentTurn
                                ? AppColors.accentHighlight
                                : Colors.white.withOpacity(0.15),
                            width: isOpponentTurn ? 2.5 : 1,
                          ),
                          boxShadow: [
                            if (isOpponentTurn)
                              BoxShadow(
                                color: AppColors.accentHighlight.withOpacity(0.5),
                                blurRadius: 10,
                                spreadRadius: 1,
                              ),
                          ],
                        ),
                        child: CircleAvatar(
                          backgroundColor: const Color(0xFF1E1B4B),
                          child: Text(
                            opponent.avatarUrl.isNotEmpty
                                ? opponent.avatarUrl
                                : (opponent.username.isNotEmpty ? opponent.username[0] : '?').toUpperCase(),
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: opponent.avatarUrl.isNotEmpty ? 22 : 18,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    opponent.username,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${opponent.cardCount} ${opponent.cardCount > 1 ? "cartes" : "carte"}',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.5),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            );
          }),

          // Center content: Claim Bubble, Pile stack, Turn badge in a single Column
          Align(
            alignment: const Alignment(0.0, 0.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 1. Claim bubble
                _buildClaimBubble(room),
                const SizedBox(height: 8),

                // 2. Pile stack and pile details
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        if (room.pileCount > 0) ...[
                          Transform.rotate(
                            angle: -0.12,
                            child: const FacedownCard(width: 64, height: 92),
                          ),
                          Transform.rotate(
                            angle: 0.08,
                            child: const FacedownCard(width: 64, height: 92),
                          ),
                          Transform.rotate(
                            angle: -0.03,
                            child: const FacedownCard(width: 64, height: 92),
                          ),
                        ] else
                          Container(
                            width: 64,
                            height: 92,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.02),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.white.withOpacity(0.05), width: 1),
                            ),
                            child: const Center(
                              child: Icon(LucideIcons.slash, color: Colors.white24, size: 24),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Pile',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      '${room.pileCount} ${room.pileCount > 1 ? "cartes" : "carte"}',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.5),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // 3. Turn status badge & timer (below pile)
                _buildTurnBadge(room, isMyTurn),
              ],
            ),
          ),

          // Bottom area: Controls, Cards, Actions in a Positioned Stack
          Positioned(
            bottom: MediaQuery.of(context).padding.bottom + 8,
            left: 0,
            right: 0,
            height: 250,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                // 1. Controls (Select Cards & PLAY) - top layer
                Positioned(
                  top: 0,
                  left: 24,
                  right: 24,
                  child: _buildControls(room, myHand, isMyTurn),
                ),
                
                // 2. Fanned hand - middle layer
                Positioned(
                  bottom: 60,
                  left: 0,
                  right: 0,
                  child: _buildFannedHand(myHand, isMyTurn, room),
                ),
                
                // 3. Bottom actions (Emoji, LIAR!, Mic) - bottom layer
                Positioned(
                  bottom: 0,
                  left: 24,
                  right: 24,
                  child: _buildBottomActions(room, canChallenge),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _orbitLine(double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: const Color(0xFF8B5CF6).withOpacity(0.04),
          width: 1.5,
        ),
      ),
    );
  }

  Widget _buildMiniCardFan(int cardCount, double rotationDirection) {
    return Stack(
      alignment: Alignment.center,
      children: List.generate(math.min(3, cardCount), (index) {
        final angle = (index - 1) * 0.25 * rotationDirection;
        return Transform.rotate(
          angle: angle,
          child: Container(
            width: 24,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFF110C24),
              border: Border.all(color: const Color(0xFF8B5CF6).withOpacity(0.5), width: 0.8),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildHeader(GameRoom room) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: () => _showMenuOptions(room),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1B4B).withOpacity(0.6),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withOpacity(0.05)),
                ),
                child: const Icon(LucideIcons.menu, color: Colors.white, size: 20),
              ),
            ),
            if (room.isComputerRoom) ...[
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _showPauseDialog(),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1B4B).withOpacity(0.6),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white.withOpacity(0.05)),
                  ),
                  child: const Icon(LucideIcons.pause, color: Colors.white, size: 20),
                ),
              ),
            ],
          ],
        ),
        
        Column(
          children: [
            const Text(
              'LIAR ARENA',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 14,
                letterSpacing: 2,
              ),
            ),
            Text(
              'Code: ${room.code}',
              style: TextStyle(
                color: Colors.white.withOpacity(0.4),
                fontSize: 10,
                letterSpacing: 1,
              ),
            ),
          ],
        ),

        GestureDetector(
          onTap: () => _showChatAlert(),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF1E1B4B).withOpacity(0.6),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withOpacity(0.05)),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(LucideIcons.messageSquare, color: Colors.white, size: 20),
                if (room.message != null)
                  Positioned(
                    top: -4,
                    right: -4,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _formatTarget(CardRank rank) {
    if (rank == CardRank.ace) return 'As';
    if (rank == CardRank.jack) return 'Valet';
    if (rank == CardRank.queen) return 'Dame';
    if (rank == CardRank.king) return 'Roi';
    return rank.display;
  }

  String _formatLastPlay(LastPlay play) {
    final count = play.count;
    return '$count ${count > 1 ? "cartes" : "carte"}';
  }

  Widget _buildClaimBubble(GameRoom room) {
    final hasLastPlay = room.lastPlay != null;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF0F0B21).withOpacity(0.92),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF3B2E68), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Current target card rank (Always visible!)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(LucideIcons.target, color: Color(0xFFC084FC), size: 12),
              const SizedBox(width: 5),
              Text(
                room.lastPlay == null
                    ? 'TARGET: Libre'
                    : 'TARGET: ${_formatTarget(room.currentRank)}',
                style: const TextStyle(
                  color: Color(0xFFC084FC),
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          if (hasLastPlay) ...[
            const SizedBox(height: 5),
            Container(width: 90, height: 0.8, color: Colors.white12),
            const SizedBox(height: 5),
            // Last play claim (Visible if there is a claim to challenge)
            Text(
              'LAST PLAY: ${_formatLastPlay(room.lastPlay!)}',
              style: TextStyle(
                color: Colors.white.withOpacity(0.65),
                fontWeight: FontWeight.w700,
                fontSize: 10,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTurnBadge(GameRoom room, bool isMyTurn) {
    final activePlayer = room.players.firstWhere(
      (p) => p.uid == room.currentTurnUid,
      orElse: () => const GamePlayer(uid: '', username: '?', cardCount: 0, isReady: false),
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: isMyTurn ? const Color(0xFF8B5CF6).withOpacity(0.15) : const Color(0xFF1E1B4B).withOpacity(0.6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isMyTurn ? const Color(0xFFC084FC) : Colors.white.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isMyTurn ? LucideIcons.play : LucideIcons.clock,
            color: isMyTurn ? const Color(0xFFC084FC) : Colors.white60,
            size: 13,
          ),
          const SizedBox(width: 6),
          Text(
            isMyTurn ? 'YOUR TURN' : '${activePlayer.username.toUpperCase()}\'S TURN',
            style: TextStyle(
              color: isMyTurn ? Colors.white : Colors.white70,
              fontWeight: FontWeight.w800,
              fontSize: 11,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 1,
            height: 10,
            color: Colors.white24,
          ),
          const SizedBox(width: 8),
          Text(
            '${_turnSeconds}s',
            style: TextStyle(
              color: isMyTurn ? const Color(0xFFC084FC) : Colors.white60,
              fontWeight: FontWeight.bold,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControls(GameRoom room, List<GameCard> myHand, bool isMyTurn) {
    final bool canPlay = isMyTurn && _selectedIndices.isNotEmpty;
    final bool canPass = isMyTurn;

    return Row(
      children: [
        // Left Button: PASS
        Expanded(
          child: GestureDetector(
            onTap: canPass ? () => _pass(room) : null,
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                gradient: canPass
                    ? const LinearGradient(
                        colors: [Color(0xFF5B21B6), Color(0xFF312E81)],
                      )
                    : null,
                color: canPass ? null : const Color(0xFF1E1B4B).withOpacity(0.3),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: canPass ? const Color(0xFFC084FC) : Colors.white.withOpacity(0.05),
                  width: 1.2,
                ),
                boxShadow: [
                  if (canPass)
                    BoxShadow(
                      color: const Color(0xFF8B5CF6).withOpacity(0.2),
                      blurRadius: 6,
                    ),
                ],
              ),
              child: Center(
                child: Text(
                  'PASS',
                  style: TextStyle(
                    color: canPass ? Colors.white : Colors.white24,
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        // Right Button: PLAY
        Expanded(
          child: GestureDetector(
            onTap: canPlay
                ? () {
                    if (room.lastPlay == null) {
                      _showClaimDialog(room, myHand);
                    } else {
                      _playCards(room, myHand, forcedRank: room.currentRank);
                    }
                  }
                : null,
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                gradient: canPlay
                    ? const LinearGradient(
                        colors: [Color(0xFF3B82F6), Color(0xFF8B5CF6)],
                      )
                    : null,
                color: canPlay ? null : const Color(0xFF1E1B4B).withOpacity(0.3),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: canPlay ? const Color(0xFF60A5FA) : Colors.white.withOpacity(0.05),
                  width: 1.2,
                ),
                boxShadow: [
                  if (canPlay)
                    BoxShadow(
                      color: const Color(0xFF8B5CF6).withOpacity(0.4),
                      blurRadius: 10,
                    ),
                ],
              ),
              child: Center(
                child: Text(
                  canPlay ? 'PLAY (${_selectedIndices.length})' : 'PLAY',
                  style: TextStyle(
                    color: canPlay ? Colors.white : Colors.white24,
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomActions(GameRoom room, bool canChallenge) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        GestureDetector(
          onTap: () => _showEmojiReactionPicker(room),
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFF1E1B4B).withOpacity(0.6),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(0.05)),
            ),
            child: const Center(
              child: Icon(LucideIcons.smile, color: Colors.white, size: 22),
            ),
          ),
        ),
        
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: GestureDetector(
              onTap: canChallenge ? () => _callLiar(room) : null,
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  gradient: canChallenge
                      ? const LinearGradient(
                          colors: [Color(0xFFEF4444), Color(0xFFB91C1C)],
                        )
                      : null,
                  color: canChallenge ? null : const Color(0xFF1E1B4B).withOpacity(0.3),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: canChallenge ? const Color(0xFFFCA5A5) : Colors.white.withOpacity(0.05),
                    width: 1.5,
                  ),
                  boxShadow: [
                     if (canChallenge)
                       BoxShadow(
                         color: Colors.red.withOpacity(0.4),
                         blurRadius: 12,
                       ),
                  ],
                ),
                child: Center(
                  child: Text(
                    '💥 LIAR! 💥',
                    style: TextStyle(
                      color: canChallenge ? Colors.white : Colors.white24,
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),

        GestureDetector(
          onTap: () => _showVoiceAlert(),
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFF1E1B4B).withOpacity(0.6),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(0.05)),
            ),
            child: const Center(
              child: Icon(LucideIcons.mic, color: Colors.white, size: 22),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFannedHand(List<GameCard> hand, bool isMyTurn, GameRoom room) {
    if (hand.isEmpty) return const SizedBox.shrink();
    
    final cardWidth = 66.0;
    final cardHeight = 100.0;
    final N = hand.length;
    
    final maxSpreadWidth = MediaQuery.of(context).size.width - 40;
    double spacing = 20.0;
    if (N > 1 && (N * spacing + cardWidth) > maxSpreadWidth) {
      spacing = (maxSpreadWidth - cardWidth) / (N - 1);
    }

    return SizedBox(
      height: cardHeight + 35,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: List.generate(N, (i) {
          final isSelected = _selectedIndices.contains(i);
          final isTarget = isMyTurn && room.lastPlay != null && hand[i].rank == room.currentRank;
          
          final relativePos = N > 1 ? (i / (N - 1)) - 0.5 : 0.0;
          final angle = relativePos * 0.4;
          
          final yOffset = math.pow(relativePos, 2) * 16.0;
          final xOffset = relativePos * (N - 1) * spacing;

          return Transform(
            transform: Matrix4.translationValues(
              xOffset,
              yOffset + (isSelected ? -22.0 : 0.0),
              0.0,
            )..rotateZ(angle),
            alignment: Alignment.bottomCenter,
            child: CardDealTransition(
              index: i,
              child: GestureDetector(
              onTap: isMyTurn
                  ? () => setState(() {
                        if (isSelected) {
                          _selectedIndices.remove(i);
                        } else {
                          if (_selectedIndices.length >= 4) {
                            _showError('You can play at most 4 cards.');
                            return;
                          }
                          _selectedIndices.add(i);
                        }
                      })
                  : null,
              child: TargetHighlightWrapper(
                enabled: isTarget,
                child: PlayingCard(
                  rank: hand[i].rank,
                  suit: hand[i].suit,
                  isSelected: isSelected,
                  width: cardWidth,
                  height: cardHeight,
                ),
              ),
            ),
          ),
        );
      }),
      ),
    );
  }

  List<Alignment> _getOpponentAlignments(int count) {
    if (count == 1) {
      return [const Alignment(0.0, -0.62)];
    } else if (count == 2) {
      return [const Alignment(0.76, -0.42), const Alignment(-0.76, -0.42)];
    } else if (count == 3) {
      return [
        const Alignment(0.76, -0.42),
        const Alignment(0.0, -0.62),
        const Alignment(-0.76, -0.42),
      ];
    } else {
      return [
        const Alignment(0.78, -0.15),
        const Alignment(0.40, -0.48),
        const Alignment(-0.40, -0.48),
        const Alignment(-0.78, -0.15),
      ];
    }
  }

  void _showClaimDialog(GameRoom room, List<GameCard> myHand) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: Color(0xFF0F0B21),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                border: Border(top: BorderSide(color: Color(0xFF3B2E68))),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'CLAIM CARD RANK',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Claim that your ${_selectedIndices.length} cards are of this rank',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withOpacity(0.5),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 55,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: CardRank.values.length,
                      itemBuilder: (context, index) {
                        final rank = CardRank.values[index];
                        final isSelected = rank == _claimedRank;
                        return GestureDetector(
                          onTap: () {
                            setModalState(() {
                              _claimedRank = rank;
                            });
                            setState(() {});
                          },
                          child: Container(
                            margin: const EdgeInsets.only(right: 8),
                            width: 50,
                            decoration: BoxDecoration(
                              gradient: isSelected ? AppGradients.primaryGradient : null,
                              color: isSelected ? null : const Color(0xFF1E1B4B),
                              border: Border.all(
                                color: isSelected ? AppColors.accentHighlight : const Color(0xFF3B2E68),
                                width: 1.5,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Center(
                              child: Text(
                                rank.display,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                  PrimaryButton(
                    text: 'CONFIRM CLAIM: ${_selectedIndices.length} ${_claimedRank.display}s',
                    onPressed: () {
                      Navigator.pop(context);
                      _playCards(room, myHand);
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showMenuOptions(GameRoom room) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0F0B21),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF3B2E68)),
        ),
        title: const Text('OPTIONS', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(LucideIcons.logOut, color: AppColors.dangerStart),
              title: const Text('Leave Room', style: TextStyle(color: AppColors.dangerStart)),
              onTap: () {
                Navigator.pop(context);
                _confirmLeave(room);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showPauseDialog() {
    setState(() {
      _isPaused = true;
    });

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: Dialog(
            backgroundColor: const Color(0xFF0F0B21),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: Color(0xFF3B2E68)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'GAME PAUSED',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'The game is paused. Take your time to think!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.6),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () {
                            Navigator.pop(context);
                            context.go('/home');
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.redAccent,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          child: const Text(
                            'Quit',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF3B82F6), Color(0xFF8B5CF6)],
                            ),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.pop(context);
                              setState(() {
                                _isPaused = false;
                                _isComputerThinking = false;
                              });
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                            child: const Text(
                              'Resume',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showEmojiReactionPicker(GameRoom room) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 20),
          decoration: const BoxDecoration(
            color: Color(0xFF0F0B21),
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('SEND REACTION', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: ['😂', '🤫', '🤔', '🤡', '☠️', '🎯'].map((emoji) {
                  return GestureDetector(
                    onTap: () async {
                      Navigator.pop(context);
                      await GameService().updateRoomMessage(room.id, '$_username reacted: $emoji');
                    },
                    child: Text(emoji, style: const TextStyle(fontSize: 36)),
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showChatAlert() {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Chat messages coming soon! 💬'),
      duration: Duration(seconds: 2),
    ));
  }

  void _showVoiceAlert() {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Voice chat coming soon! 🎙️'),
      duration: Duration(seconds: 2),
    ));
  }

  Widget _buildGameOver(GameRoom room) {
    final winner = room.players.firstWhere(
      (p) => p.uid == room.winnerId,
      orElse: () => const GamePlayer(uid: '', username: 'Someone', cardCount: 0, isReady: false),
    );
    final didWin = room.winnerId == _myUid;
    return Scaffold(
      backgroundColor: AppColors.bgPrimary,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(didWin ? '🏆' : '😔', style: const TextStyle(fontSize: 80)),
              const SizedBox(height: 20),
              Text(
                didWin ? 'YOU WIN!' : '${winner.username} Wins!',
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: didWin ? AppColors.gold : AppColors.textSecondary),
              ),
              const SizedBox(height: 48),
              GestureDetector(
                onTap: () {
                  context.go('/results?victory=$didWin');
                },
                child: Container(
                  width: double.infinity,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF8B5CF6), Color(0xFFEC4899)],
                    ),
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFEC4899).withOpacity(0.3),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Text(
                      'VIEW REWARDS & STATS',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              GestureDetector(
                onTap: () => context.go('/home'),
                child: Container(
                  width: double.infinity,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.04),
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.1),
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      'GO HOME',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }


  Widget _buildLoading() => const Scaffold(
    backgroundColor: AppColors.bgPrimary,
    body: Center(child: EvilSpadeLoader(message: 'Loading Arena...')),
  );

  void _confirmLeave(GameRoom room) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgSecondary,
        title: Text('Leave Game?', style: Theme.of(context).textTheme.titleMedium),
        content: Text('You will forfeit.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await GameService().leaveRoom(room.id, room);
              if (mounted) context.go('/home');
            },
            child: Text('Leave', style: TextStyle(color: AppColors.dangerStart)),
          ),
        ],
      ),
    );
  }

  Widget _buildBg() => Container(
    color: AppColors.bgPrimary,
    child: Stack(children: [
      Positioned(top: 0, right: -50, child: _blob(AppColors.accentStart, 220, 0.08)),
      Positioned(bottom: 80, left: -60, child: _blob(AppColors.accentEnd, 280, 0.06)),
    ]),
  );

  Widget _blob(Color c, double size, double opacity) => Container(
    width: size, height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(colors: [c.withOpacity(opacity), c.withOpacity(0)]),
    ),
  );
}

class TargetHighlightWrapper extends StatefulWidget {
  final Widget child;
  final bool enabled;

  const TargetHighlightWrapper({
    Key? key,
    required this.child,
    required this.enabled,
  }) : super(key: key);

  @override
  State<TargetHighlightWrapper> createState() => _TargetHighlightWrapperState();
}

class _TargetHighlightWrapperState extends State<TargetHighlightWrapper>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _bounceAnimation;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _bounceAnimation = Tween<double>(begin: 0.0, end: -8.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
        reverseCurve: const Interval(0.5, 1.0, curve: Curves.easeIn),
      ),
    );

    _glowAnimation = Tween<double>(begin: 4.0, end: 16.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    );

    if (widget.enabled) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(TargetHighlightWrapper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled != oldWidget.enabled) {
      if (widget.enabled) {
        _controller.repeat(reverse: true);
      } else {
        _controller.stop();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _bounceAnimation.value),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFC084FC).withOpacity(0.8),
                  blurRadius: _glowAnimation.value,
                  spreadRadius: _glowAnimation.value / 4,
                ),
              ],
            ),
            child: widget.child,
          ),
        );
      },
    );
  }
}

class CardDealTransition extends StatefulWidget {
  final Widget child;
  final int index;

  const CardDealTransition({
    Key? key,
    required this.child,
    required this.index,
  }) : super(key: key);

  @override
  State<CardDealTransition> createState() => _CardDealTransitionState();
}

class _CardDealTransitionState extends State<CardDealTransition>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _slideAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _slideAnimation = Tween<double>(begin: 250.0, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );

    _scaleAnimation = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );

    // Staggered delay for dealing cards
    Future.delayed(Duration(milliseconds: widget.index * 60), () {
      if (mounted) {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _slideAnimation.value),
          child: Transform.scale(
            scale: _scaleAnimation.value,
            child: Opacity(
              opacity: _controller.value.clamp(0.0, 1.0),
              child: widget.child,
            ),
          ),
        );
      },
    );
  }
}
