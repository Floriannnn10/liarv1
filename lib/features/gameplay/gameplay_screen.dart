import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme.dart';
import '../../core/widgets/index.dart';
import '../../models/game_models.dart';
import '../../services/game_service.dart';
import '../../services/auth_service.dart';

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
  bool _showCardPicker = false; // show rank picker only when PLAY is tapped

  String get _myUid => AuthService().currentUser?.uid ?? '';

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      duration: const Duration(milliseconds: 1400),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  // ── Actions ────────────────────────────────────────────────────────────────

  Future<void> _playCards(GameRoom room, List<GameCard> myHand) async {
    if (_selectedIndices.isEmpty) { _showError('Select at least 1 card.'); return; }
    setState(() => _isActing = true);
    try {
      await GameService().playCards(
        roomId: room.id,
        room: room,
        selectedCards: _selectedIndices.map((i) => myHand[i]).toList(),
        claimedRank: _claimedRank,
      );
      setState(() { _selectedIndices.clear(); _showCardPicker = false; });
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

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (widget.roomId == null) return _buildNoRoom();

    return StreamBuilder<GameRoom>(
      stream: GameService().roomStream(widget.roomId!),
      builder: (context, snap) {
        if (!snap.hasData) return _buildLoading();
        final room = snap.data!;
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
    final canChallenge = room.lastPlay != null && room.lastPlay!.uid != _myUid;
    final opponents = room.players.where((p) => p.uid != _myUid).toList();

    return Scaffold(
      backgroundColor: AppColors.bgPrimary,
      body: Stack(
        children: [
          Positioned.fill(child: _buildBg()),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(room),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        const SizedBox(height: 8),
                        _buildOpponents(opponents),
                        const SizedBox(height: 16),
                        _buildCenter(room),
                        if (room.message != null) ...[
                          const SizedBox(height: 10),
                          _buildMessage(room.message!),
                        ],
                        const SizedBox(height: 12),
                        _buildTurnBadge(room, isMyTurn),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
                _buildBottomPanel(room, myHand, isMyTurn, canChallenge),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(GameRoom room) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GlassIconButton(
            icon: LucideIcons.logOut,
            size: 40,
            onPressed: () => _confirmLeave(room),
          ),
          Text('LIAR', style: Theme.of(context).textTheme.headlineSmall),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.glassBorder),
            ),
            child: Text(room.code,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    letterSpacing: 2, color: AppColors.accentHighlight)),
          ),
        ],
      ),
    );
  }

  Widget _buildOpponents(List<GamePlayer> opponents) {
    if (opponents.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 20,
      runSpacing: 12,
      alignment: WrapAlignment.center,
      children: opponents.map((p) => _opponentChip(p)).toList(),
    );
  }

  Widget _opponentChip(GamePlayer p) {
    return Column(
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: AppGradients.primaryGradient,
            boxShadow: [BoxShadow(color: AppColors.accentEnd.withOpacity(0.3), blurRadius: 10)],
          ),
          child: Center(
            child: Text(
              p.username.isNotEmpty ? p.username[0].toUpperCase() : '?',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18),
            ),
          ),
        ),
        const SizedBox(height: 5),
        Text(p.username, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
        Text('${p.cardCount} 🃏', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.textSecondary)),
      ],
    );
  }

  Widget _buildCenter(GameRoom room) {
    return Column(
      children: [
        // Last claim
        if (room.lastPlay != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.accentStart.withOpacity(0.15),
              border: Border.all(color: AppColors.accentHighlight.withOpacity(0.5)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${room.lastPlay!.username} claimed ${room.lastPlay!.label}',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(color: AppColors.accentHighlight),
            ),
          ),
        const SizedBox(height: 12),
        // Pile
        AnimatedBuilder(
          animation: _glowController,
          builder: (_, __) => Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surface,
              border: Border.all(color: AppColors.accentHighlight.withOpacity(0.35)),
              boxShadow: [BoxShadow(
                color: AppColors.accentEnd.withOpacity(0.2 + 0.15 * _glowController.value),
                blurRadius: 24 + 10 * _glowController.value,
              )],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(LucideIcons.layers, color: AppColors.accentEnd, size: 26),
                const SizedBox(height: 3),
                Text('${room.pileCount}',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w900, color: AppColors.accentHighlight)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text('cards in pile',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
      ],
    );
  }

  Widget _buildMessage(String msg) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Text(msg,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
    );
  }

  Widget _buildTurnBadge(GameRoom room, bool isMyTurn) {
    final turnerName = room.players
        .firstWhere((p) => p.uid == room.currentTurnUid,
            orElse: () => GamePlayer(uid: '', username: '?', cardCount: 0, isReady: false))
        .username;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        gradient: isMyTurn ? AppGradients.primaryGradient : null,
        color: isMyTurn ? null : AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: isMyTurn ? null : Border.all(color: AppColors.glassBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(isMyTurn ? LucideIcons.play : LucideIcons.clock, color: Colors.white, size: 14),
          const SizedBox(width: 8),
          Text(
            isMyTurn ? 'YOUR TURN' : '$turnerName\'s turn',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(color: Colors.white),
          ),
        ],
      ),
    );
  }

  // ── Bottom panel (hand + 3 action buttons) ─────────────────────────────────

  Widget _buildBottomPanel(GameRoom room, List<GameCard> myHand, bool isMyTurn, bool canChallenge) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.bgSecondary,
        border: Border(top: BorderSide(color: AppColors.glassBorder)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // My hand
          _buildHand(myHand, isMyTurn),
          const SizedBox(height: 12),

          // Rank picker (shows only when PLAY mode is active and cards selected)
          if (_showCardPicker && _selectedIndices.isNotEmpty) ...[
            _buildRankPicker(),
            const SizedBox(height: 10),
          ],

          // ── 3 Action buttons ──
          if (isMyTurn || canChallenge)
            _buildActionButtons(room, myHand, isMyTurn, canChallenge)
          else
            _buildWaiting(),
        ],
      ),
    );
  }

  Widget _buildHand(List<GameCard> myHand, bool isMyTurn) {
    if (myHand.isEmpty) {
      return Center(
        child: Text('No cards', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
      );
    }
    return SizedBox(
      height: 96,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: List.generate(myHand.length, (i) {
            final selected = _selectedIndices.contains(i);
            return GestureDetector(
              onTap: isMyTurn
                  ? () => setState(() {
                        if (selected) { _selectedIndices.remove(i); }
                        else { _selectedIndices.add(i); }
                        _showCardPicker = _selectedIndices.isNotEmpty;
                      })
                  : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                transform: Matrix4.translationValues(0, selected ? -12 : 0, 0),
                child: PlayingCard(
                  rank: myHand[i].rank,
                  suit: myHand[i].suit,
                  isSelected: selected,
                  width: 56,
                  height: 84,
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildRankPicker() {
    return Row(
      children: [
        Text('Claim:',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
        const SizedBox(width: 8),
        Expanded(
          child: SizedBox(
            height: 34,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: CardRank.values.length,
              itemBuilder: (_, i) {
                final rank = CardRank.values[i];
                final active = rank == _claimedRank;
                return GestureDetector(
                  onTap: () => setState(() => _claimedRank = rank),
                  child: Container(
                    margin: const EdgeInsets.only(right: 6),
                    width: 34,
                    decoration: BoxDecoration(
                      color: active ? AppColors.accentEnd : AppColors.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: active ? AppColors.accentEnd : AppColors.glassBorder),
                    ),
                    child: Center(
                      child: Text(rank.display,
                          style: TextStyle(
                            color: active ? Colors.white : AppColors.textSecondary,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          )),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  /// The 3 action buttons: LIAR! | PASS | PLAY
  Widget _buildActionButtons(GameRoom room, List<GameCard> myHand, bool isMyTurn, bool canChallenge) {
    // In PLAY mode (cards selected): show PLAY button + cancel
    if (_showCardPicker && _selectedIndices.isNotEmpty && isMyTurn) {
      return Row(
        children: [
          // Cancel selection
          GlassIconButton(
            icon: LucideIcons.x,
            size: 48,
            onPressed: () => setState(() { _selectedIndices.clear(); _showCardPicker = false; }),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: PrimaryButton(
              text: 'PLAY ${_selectedIndices.length} CARD${_selectedIndices.length > 1 ? "S" : ""} as ${_claimedRank.display}',
              isLoading: _isActing,
              onPressed: _isActing ? null : () => _playCards(room, myHand),
            ),
          ),
        ],
      );
    }

    // Default: show the 3 action buttons
    return Row(
      children: [
        // LIAR! — only if there's a play to challenge AND it's not my own play
        if (canChallenge)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 6),
              child: _ActionButton(
                label: 'LIAR!',
                icon: LucideIcons.zap,
                color: AppColors.dangerStart,
                isLoading: _isActing,
                onTap: () => _callLiar(room),
              ),
            ),
          ),

        // PASS — only on your turn when there's something to pass on
        if (isMyTurn && room.lastPlay != null)
          Expanded(
            child: Padding(
              padding: canChallenge ? const EdgeInsets.only(right: 6) : const EdgeInsets.only(right: 6),
              child: _ActionButton(
                label: 'PASS',
                icon: LucideIcons.skipForward,
                color: AppColors.textSecondary,
                isLoading: _isActing,
                onTap: () => _pass(room),
              ),
            ),
          ),

        // PLAY — only on your turn
        if (isMyTurn)
          Expanded(
            child: _ActionButton(
              label: 'PLAY',
              icon: LucideIcons.play,
              color: AppColors.accentEnd,
              isLoading: _isActing,
              onTap: () => setState(() => _showCardPicker = true),
            ),
          ),
      ],
    );
  }

  Widget _buildWaiting() {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Center(
        child: Text('Waiting for other player…',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
      ),
    );
  }

  // ── Game over ──────────────────────────────────────────────────────────────

  Widget _buildGameOver(GameRoom room) {
    final winner = room.players.firstWhere(
      (p) => p.uid == room.winnerId,
      orElse: () => GamePlayer(uid: '', username: 'Someone', cardCount: 0, isReady: false),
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
              PrimaryButton(text: 'HOME', onPressed: () => context.go('/home')),
              const SizedBox(height: 14),
              OutlinedButton(
                onPressed: () => context.go('/room'),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.accentHighlight),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Text('PLAY AGAIN',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(color: AppColors.accentHighlight)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Misc ───────────────────────────────────────────────────────────────────

  Widget _buildNoRoom() {
    return Scaffold(
      backgroundColor: AppColors.bgPrimary,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(LucideIcons.gamepad2, color: AppColors.accentHighlight, size: 64),
            const SizedBox(height: 20),
            Text('No active game', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 40),
            PrimaryButton(text: 'FIND A GAME', onPressed: () => context.go('/room')),
          ],
        ),
      ),
    );
  }

  Widget _buildLoading() => Scaffold(
    backgroundColor: AppColors.bgPrimary,
    body: const Center(child: CircularProgressIndicator(color: AppColors.accentEnd)),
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

// ── Reusable action button ─────────────────────────────────────────────────

class _ActionButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  final bool isLoading;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    this.onTap,
    this.isLoading = false,
  });

  @override
  State<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<_ActionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) { setState(() => _pressed = false); widget.onTap?.call(); },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          height: 52,
          decoration: BoxDecoration(
            color: widget.color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: widget.color.withOpacity(0.5)),
          ),
          child: widget.isLoading
              ? Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: widget.color, strokeWidth: 2)))
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(widget.icon, color: widget.color, size: 18),
                    const SizedBox(height: 2),
                    Text(widget.label,
                        style: TextStyle(
                          color: widget.color,
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                          letterSpacing: 0.5,
                        )),
                  ],
                ),
        ),
      ),
    );
  }
}
