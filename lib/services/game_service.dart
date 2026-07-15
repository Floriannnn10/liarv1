import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/game_models.dart';

/// Handles all Firestore game operations: create/join room, deal cards,
/// play cards, call LIAR, and real-time listeners.
class GameService {
  static final GameService _instance = GameService._internal();
  factory GameService() => _instance;
  GameService._internal();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _uid => _auth.currentUser!.uid;
  String get _username =>
      _auth.currentUser?.displayName ?? _auth.currentUser?.email ?? 'Player';

  // ── Room creation ─────────────────────────────────────────────────────────

  /// Generates a unique 6-character room code.
  String _generateCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rng = Random();
    return List.generate(6, (_) => chars[rng.nextInt(chars.length)]).join();
  }

  /// Creates a new room and returns its document ID.
  Future<String> createRoom() async {
    final code = _generateCode();
    final player = GamePlayer(
      uid: _uid,
      username: _username,
      cardCount: 0,
      isReady: true,
    );

    final ref = await _db.collection('rooms').add({
      'code': code,
      'hostId': _uid,
      'status': 'waiting',
      'players': [player.toMap()],
      'currentTurnIndex': 0,
      'currentRank': 0, // Ace
      'pileCount': 0,
      'lastPlay': null,
      'winnerId': null,
      'message': null,
      'createdAt': FieldValue.serverTimestamp(),
    });

    return ref.id;
  }

  /// Joins an existing room by code. Returns the room ID.
  Future<String> joinRoom(String code) async {
    final query = await _db
        .collection('rooms')
        .where('code', isEqualTo: code.toUpperCase())
        .where('status', isEqualTo: 'waiting')
        .limit(1)
        .get();

    if (query.docs.isEmpty) throw Exception('Room not found or already started.');

    final roomId = query.docs.first.id;
    final roomData = query.docs.first.data();
    final players = List<dynamic>.from(roomData['players'] ?? []);

    // Check not already in room
    final alreadyIn = players.any((p) => (p as Map)['uid'] == _uid);
    if (!alreadyIn) {
      if (players.length >= 6) throw Exception('Room is full (max 6 players).');
      final newPlayer = GamePlayer(
        uid: _uid,
        username: _username,
        cardCount: 0,
        isReady: true,
      );
      players.add(newPlayer.toMap());
      await _db.collection('rooms').doc(roomId).update({'players': players});
    }

    return roomId;
  }

  // ── Game start / deal ─────────────────────────────────────────────────────

  /// Deals cards to all players and starts the game. Host only.
  Future<void> startGame(String roomId) async {
    final roomDoc = await _db.collection('rooms').doc(roomId).get();
    final data = roomDoc.data()!;
    if (data['hostId'] != _uid) throw Exception('Only the host can start the game.');

    final room = GameRoom.fromMap(roomId, data);
    if (room.players.length < 2) throw Exception('Need at least 2 players.');

    // Shuffle and deal deck
    final deck = GameCard.fullDeck..shuffle(Random());
    final playerCount = room.players.length;
    final hands = List.generate(playerCount, (_) => <GameCard>[]);

    for (int i = 0; i < deck.length; i++) {
      hands[i % playerCount].add(deck[i]);
    }

    // Write each player's hand to a subcollection (private)
    final batch = _db.batch();
    final updatedPlayers = <Map<String, dynamic>>[];

    for (int i = 0; i < room.players.length; i++) {
      final player = room.players[i];
      final hand = hands[i];

      // Store hand in private subcollection
      final handRef = _db
          .collection('rooms')
          .doc(roomId)
          .collection('hands')
          .doc(player.uid);
      batch.set(handRef, {
        'cards': hand.map((c) => c.toCode()).toList(),
      });

      updatedPlayers.add({
        ...player.toMap(),
        'cardCount': hand.length,
      });
    }

    // Update room state
    final roomRef = _db.collection('rooms').doc(roomId);
    batch.update(roomRef, {
      'status': 'playing',
      'players': updatedPlayers,
      'currentTurnIndex': 0,
      'currentRank': 0, // Start with Ace
      'pileCount': 0,
      'lastPlay': null,
      'message': '${room.players[0].username}\'s turn — play ACES',
    });

    await batch.commit();
  }

  // ── Gameplay ──────────────────────────────────────────────────────────────

  /// Returns the current player's hand from Firestore.
  Future<List<GameCard>> getMyHand(String roomId) async {
    final doc = await _db
        .collection('rooms')
        .doc(roomId)
        .collection('hands')
        .doc(_uid)
        .get();
    if (!doc.exists) return [];
    final codes = List<String>.from(doc.data()?['cards'] ?? []);
    return codes.map(GameCard.fromCode).toList();
  }

  /// Stream of the current player's hand (updates in real time).
  Stream<List<GameCard>> myHandStream(String roomId) {
    return _db
        .collection('rooms')
        .doc(roomId)
        .collection('hands')
        .doc(_uid)
        .snapshots()
        .map((doc) {
      if (!doc.exists) return [];
      final codes = List<String>.from(doc.data()?['cards'] ?? []);
      return codes.map(GameCard.fromCode).toList();
    });
  }

  /// Plays [cards] face-down, claiming they are all [claimedRank].
  Future<void> playCards({
    required String roomId,
    required GameRoom room,
    required List<GameCard> selectedCards,
    required CardRank claimedRank,
  }) async {
    if (room.currentTurnUid != _uid) throw Exception('Not your turn!');
    if (selectedCards.isEmpty) throw Exception('Select at least 1 card.');

    // Get my current hand
    final myHand = await getMyHand(roomId);
    final selectedCodes = selectedCards.map((c) => c.toCode()).toList();
    final newHand = myHand.where((c) => !selectedCodes.contains(c.toCode())).toList();

    // Find current player index
    final myIndex = room.players.indexWhere((p) => p.uid == _uid);
    final myPlayer = room.players[myIndex];

    final lastPlay = LastPlay(
      uid: _uid,
      username: _username,
      count: selectedCards.length,
      claimedRank: claimedRank,
      actualCardCodes: selectedCodes,
    );

    // Update player card counts
    final updatedPlayers = room.players.map((p) {
      if (p.uid == _uid) {
        return {...p.toMap(), 'cardCount': newHand.length};
      }
      return p.toMap();
    }).toList();

    // Next turn index
    final nextIndex = (myIndex + 1) % room.players.length;
    final nextPlayer = room.players[nextIndex];

    // Check win condition
    final didWin = newHand.isEmpty;
    final nextRankIndex = (claimedRank.index2 + 1) % 13;

    final batch = _db.batch();

    // Update hand
    batch.set(
      _db.collection('rooms').doc(roomId).collection('hands').doc(_uid),
      {'cards': newHand.map((c) => c.toCode()).toList()},
    );

    // Update room
    batch.update(_db.collection('rooms').doc(roomId), {
      'players': updatedPlayers,
      'lastPlay': lastPlay.toMap(),
      'pileCount': room.pileCount + selectedCards.length,
      'currentTurnIndex': nextIndex,
      'currentRank': nextRankIndex,
      'consecutivePasses': 0,
      'status': didWin ? 'finished' : 'playing',
      'winnerId': didWin ? _uid : null,
      'message': didWin
          ? '🏆 ${myPlayer.username} wins!'
          : '${myPlayer.username} played ${selectedCards.length} ${claimedRank.display}(s). '
              '${nextPlayer.username}\'s turn — call ${CardRank.values[nextRankIndex].display}s or LIAR!',
    });

    await batch.commit();
  }

  /// Calls LIAR on the last play. Resolves the challenge.
  Future<void> callLiar({
    required String roomId,
    required GameRoom room,
  }) async {
    if (room.lastPlay == null) throw Exception('No play to challenge!');
    if (room.lastPlay!.uid == _uid) throw Exception('You cannot challenge your own play!');

    final lastPlay = room.lastPlay!;
    final actualCards = lastPlay.actualCardCodes.map(GameCard.fromCode).toList();

    // Were they lying? (any card not matching the claimed rank)
    final wasLying =
        actualCards.any((c) => c.rank.index2 != lastPlay.claimedRank.index2);

    // The loser picks up all pile cards
    final loserUid = wasLying ? lastPlay.uid : _uid;
    final loserUsername = wasLying ? lastPlay.username : _username;
    final challengerUsername = _username;

    // Get loser's current hand
    final loserHandDoc = await _db
        .collection('rooms')
        .doc(roomId)
        .collection('hands')
        .doc(loserUid)
        .get();
    final loserHandCodes = List<String>.from(loserHandDoc.data()?['cards'] ?? []);

    // Add pile cards to loser's hand (simplified: add `pileCount` face-down cards)
    // In a real game you'd track all pile cards — here we generate equivalents
    final rng = Random();
    final deck = GameCard.fullDeck;
    final extraCards = List.generate(
      room.pileCount,
      (_) => deck[rng.nextInt(deck.length)].toCode(),
    );
    final newLoserHand = [...loserHandCodes, ...extraCards];

    // Update loser hand in Firestore
    final updatedPlayers = room.players.map((p) {
      if (p.uid == loserUid) {
        return {...p.toMap(), 'cardCount': newLoserHand.length};
      }
      return p.toMap();
    }).toList();

    final batch = _db.batch();

    batch.set(
      _db.collection('rooms').doc(roomId).collection('hands').doc(loserUid),
      {'cards': newLoserHand},
    );

    // Next turn: loser plays next
    final loserIndex = room.players.indexWhere((p) => p.uid == loserUid);

    batch.update(_db.collection('rooms').doc(roomId), {
      'players': updatedPlayers,
      'pileCount': 0,
      'lastPlay': null,
      'currentTurnIndex': loserIndex,
      'currentRank': 0,
      'consecutivePasses': 0,
      'message': wasLying
          ? '🎯 $challengerUsername caught ${lastPlay.username} lying! '
              '${loserUsername} takes ${room.pileCount} cards!'
          : '😮 $challengerUsername was wrong! '
              '${loserUsername} takes ${room.pileCount} cards!',
    });

    await batch.commit();
  }

  // ── Pass ──────────────────────────────────────────────────────────────────

  /// Current player passes their turn without playing or challenging.
  /// Use when you believe the last claim but don't want to play.
  /// The lastPlay is kept so the next player can still call LIAR!
  Future<void> pass({
    required String roomId,
    required GameRoom room,
  }) async {
    if (room.currentTurnUid != _uid) throw Exception('Not your turn!');

    final myIndex = room.players.indexWhere((p) => p.uid == _uid);
    final nextIndex = (myIndex + 1) % room.players.length;
    final nextPlayer = room.players[nextIndex];

    // Track consecutive passes — if everyone has passed in a round,
    // the pile is cleared and the last player who played starts fresh.
    final newPassCount = (room.consecutivePasses) + 1;
    final totalOtherPlayers = room.players.length - 1;
    final allPassed = newPassCount >= totalOtherPlayers && room.lastPlay != null;

    if (allPassed) {
      // Everyone believed the last play — clear the pile, last player starts
      final lastPlayerIndex =
          room.players.indexWhere((p) => p.uid == room.lastPlay!.uid);
      await _db.collection('rooms').doc(roomId).update({
        'currentTurnIndex': lastPlayerIndex,
        'lastPlay': null,
        'pileCount': 0,
        'consecutivePasses': 0,
        'currentRank': 0,
        'message':
            '✅ Everyone believed ${room.lastPlay!.username}! Pile cleared. ${room.lastPlay!.username} plays next.',
      });
    } else {
      await _db.collection('rooms').doc(roomId).update({
        'currentTurnIndex': nextIndex,
        'consecutivePasses': newPassCount,
        'message':
            '⏭️ ${room.players[myIndex].username} passed. ${nextPlayer.username}\'s turn — LIAR!, Pass, or Play.',
      });
    }
  }


  // ── Real-time stream ──────────────────────────────────────────────────────

  /// Real-time stream of the room document.
  Stream<GameRoom> roomStream(String roomId) {
    return _db.collection('rooms').doc(roomId).snapshots().map(
          (doc) => GameRoom.fromMap(doc.id, doc.data() ?? {}),
        );
  }

  /// Leaves the room (removes the player from the players list).
  Future<void> leaveRoom(String roomId, GameRoom room) async {
    final updatedPlayers =
        room.players.where((p) => p.uid != _uid).map((p) => p.toMap()).toList();

    if (updatedPlayers.isEmpty || room.hostId == _uid) {
      // Last player or host leaving — delete room
      await _db.collection('rooms').doc(roomId).delete();
    } else {
      await _db.collection('rooms').doc(roomId).update({
        'players': updatedPlayers,
        'hostId': updatedPlayers.first['uid'],
      });
    }
  }
}
