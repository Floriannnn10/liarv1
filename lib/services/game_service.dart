import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/game_models.dart';
import 'auth_service.dart';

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
    final profile = await AuthService().getUserProfile();
    final name = profile?['username'] ?? _username;
    final avatar = profile?['avatarUrl'] ?? '';

    final player = GamePlayer(
      uid: _uid,
      username: name,
      cardCount: 0,
      isReady: true,
      avatarUrl: avatar,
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
      
      final profile = await AuthService().getUserProfile();
      final name = profile?['username'] ?? _username;
      final avatar = profile?['avatarUrl'] ?? '';

      final newPlayer = GamePlayer(
        uid: _uid,
        username: name,
        cardCount: 0,
        isReady: true,
        avatarUrl: avatar,
      );
      players.add(newPlayer.toMap());
      await _db.collection('rooms').doc(roomId).update({'players': players});
    }

    return roomId;
  }

  /// Searches for an existing matchmaking room or creates one.
  Future<String> findOrCreateMatchmakingRoom() async {
    final query = await _db
        .collection('rooms')
        .where('isMatchmaking', isEqualTo: true)
        .where('status', isEqualTo: 'waiting')
        .limit(5)
        .get();

    final profile = await AuthService().getUserProfile();
    final name = profile?['username'] ?? _username;
    final avatar = profile?['avatarUrl'] ?? '';

    // Search for a matchmaking room that has space
    for (final doc in query.docs) {
      final data = doc.data();
      final players = List<dynamic>.from(data['players'] ?? []);
      
      if (players.length < 4) {
        final roomId = doc.id;
        final alreadyIn = players.any((p) => (p as Map)['uid'] == _uid);
        
        if (!alreadyIn) {
          final newPlayer = GamePlayer(
            uid: _uid,
            username: name,
            cardCount: 0,
            isReady: true,
            avatarUrl: avatar,
          );
          players.add(newPlayer.toMap());
          await _db.collection('rooms').doc(roomId).update({'players': players});
        }
        return roomId;
      }
    }

    // Create a new matchmaking room if none found
    final code = _generateCode();
    final player = GamePlayer(
      uid: _uid,
      username: name,
      cardCount: 0,
      isReady: true,
      avatarUrl: avatar,
    );

    final ref = await _db.collection('rooms').add({
      'code': code,
      'hostId': _uid,
      'status': 'waiting',
      'isMatchmaking': true,
      'players': [player.toMap()],
      'currentTurnIndex': 0,
      'currentRank': 0,
      'pileCount': 0,
      'lastPlay': null,
      'winnerId': null,
      'message': null,
      'createdAt': FieldValue.serverTimestamp(),
    });

    return ref.id;
  }

  // ── Game start / deal ─────────────────────────────────────────────────────

  /// Deals cards to all players and starts the game. Host only.
  Future<void> startGame(String roomId) async {
    final roomDoc = await _db.collection('rooms').doc(roomId).get();
    final data = roomDoc.data()!;
    if (data['hostId'] != _uid) throw Exception('Only the host can start the game.');

    final room = GameRoom.fromMap(roomId, data);
    if (room.players.length < 2) throw Exception('Need at least 2 players.');

    // Shuffle and deal deck (distribute all 52 cards round-robin)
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

  /// Returns any player's hand from Firestore (useful for bots/computer).
  Future<List<GameCard>> getPlayerHand(String roomId, String playerUid) async {
    final doc = await _db
        .collection('rooms')
        .doc(roomId)
        .collection('hands')
        .doc(playerUid)
        .get();
    if (!doc.exists) return [];
    final codes = List<String>.from(doc.data()?['cards'] ?? []);
    return codes.map(GameCard.fromCode).toList();
  }

  /// Creates a new room with 3 computer players and starts the game immediately.
  Future<String> createComputerRoom() async {
    final code = _generateCode();
    final profile = await AuthService().getUserProfile();
    final name = profile?['username'] ?? _username;
    final avatar = profile?['avatarUrl'] ?? '';

    final player = GamePlayer(
      uid: _uid,
      username: name,
      cardCount: 0,
      isReady: true,
      avatarUrl: avatar,
    );

    final computer1 = GamePlayer(
      uid: 'computer_1',
      username: 'Computer Alpha 🤖',
      cardCount: 0,
      isReady: true,
      avatarUrl: '🤖',
    );

    final computer2 = GamePlayer(
      uid: 'computer_2',
      username: 'Computer Beta 🤖',
      cardCount: 0,
      isReady: true,
      avatarUrl: '🤖',
    );

    final computer3 = GamePlayer(
      uid: 'computer_3',
      username: 'Computer Gamma 🤖',
      cardCount: 0,
      isReady: true,
      avatarUrl: '🤖',
    );

    final players = [player, computer1, computer2, computer3];
    final playerCount = players.length;

    // Create the room document
    final roomRef = await _db.collection('rooms').add({
      'code': code,
      'hostId': _uid,
      'status': 'playing', // Start directly
      'isComputerRoom': true,
      'players': players.map((p) => p.toMap()).toList(),
      'currentTurnIndex': 0,
      'currentRank': 0, // Ace
      'pileCount': 0,
      'lastPlay': null,
      'winnerId': null,
      'message': '$name\'s turn — play ACES',
      'consecutivePasses': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });

    final roomId = roomRef.id;

    // Shuffle and deal cards round-robin
    final deck = GameCard.fullDeck..shuffle(Random());
    final hands = List.generate(playerCount, (_) => <GameCard>[]);

    for (int i = 0; i < deck.length; i++) {
      hands[i % playerCount].add(deck[i]);
    }

    final batch = _db.batch();
    final updatedPlayers = <Map<String, dynamic>>[];

    for (int i = 0; i < players.length; i++) {
      final p = players[i];
      final hand = hands[i];

      final handRef = _db
          .collection('rooms')
          .doc(roomId)
          .collection('hands')
          .doc(p.uid);
      
      batch.set(handRef, {
        'cards': hand.map((c) => c.toCode()).toList(),
      });

      updatedPlayers.add({
        ...p.toMap(),
        'cardCount': hand.length,
      });
    }

    // Update player card counts in room
    batch.update(roomRef, {'players': updatedPlayers});
    await batch.commit();

    return roomId;
  }

  /// Fills the remaining slots in the matchmaking room with bots and starts the game.
  Future<void> addBotsAndStartMatch(String roomId) async {
    final roomDoc = await _db.collection('rooms').doc(roomId).get();
    if (!roomDoc.exists) throw Exception('Room not found');
    final data = roomDoc.data()!;
    final room = GameRoom.fromMap(roomId, data);
    
    final currentPlayers = List<GamePlayer>.from(room.players);
    if (currentPlayers.length >= 4) {
      // Just start
      await startGame(roomId);
      return;
    }

    final botNames = ['Computer Alpha 🤖', 'Computer Beta 🤖', 'Computer Gamma 🤖'];
    int botCount = 0;
    while (currentPlayers.length < 4) {
      final botUid = 'computer_${botCount + 1}_${DateTime.now().millisecondsSinceEpoch}';
      final botName = botNames[botCount % botNames.length];
      currentPlayers.add(GamePlayer(
        uid: botUid,
        username: botName,
        cardCount: 0,
        isReady: true,
        avatarUrl: '🤖',
      ));
      botCount++;
    }

    // Update room players first
    await _db.collection('rooms').doc(roomId).update({
      'players': currentPlayers.map((p) => p.toMap()).toList(),
    });

    // Start game (this handles dealing and setting state to playing)
    await startGame(roomId);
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

  String _formatRankFrench(CardRank rank, int count) {
    if (rank == CardRank.ace) return 'As';
    if (rank == CardRank.jack) return count > 1 ? 'Valets' : 'Valet';
    if (rank == CardRank.queen) return count > 1 ? 'Dames' : 'Dame';
    if (rank == CardRank.king) return count > 1 ? 'Rois' : 'Roi';
    return rank.display;
  }

  /// Plays [cards] face-down, claiming they are all [claimedRank].
  Future<void> playCards({
    required String roomId,
    required GameRoom room,
    required List<GameCard> selectedCards,
    required CardRank claimedRank,
    String? actingUid,
    String? actingUsername,
  }) async {
    final uid = actingUid ?? _uid;
    final username = actingUsername ?? _username;

    if (room.currentTurnUid != uid) throw Exception('Not your turn!');
    if (selectedCards.isEmpty) throw Exception('Select at least 1 card.');

    // Get acting player's current hand
    final doc = await _db
        .collection('rooms')
        .doc(roomId)
        .collection('hands')
        .doc(uid)
        .get();
    final myHandCodes = doc.exists ? List<String>.from(doc.data()?['cards'] ?? []) : <String>[];
    final selectedCodes = selectedCards.map((c) => c.toCode()).toList();
    
    // Remove selected cards from myHand codes
    final newHandCodes = List<String>.from(myHandCodes);
    for (final code in selectedCodes) {
      newHandCodes.remove(code);
    }

    // Find current player index
    final myIndex = room.players.indexWhere((p) => p.uid == uid);
    final myPlayer = room.players[myIndex];

    final lastPlay = LastPlay(
      uid: uid,
      username: username,
      count: selectedCards.length,
      claimedRank: claimedRank,
      actualCardCodes: selectedCodes,
    );

    // Update player card counts
    final updatedPlayers = room.players.map((p) {
      if (p.uid == uid) {
        return {...p.toMap(), 'cardCount': newHandCodes.length};
      }
      return p.toMap();
    }).toList();

    // Next turn index
    final nextIndex = (myIndex + 1) % room.players.length;
    final nextPlayer = room.players[nextIndex];

    // Check win condition
    final didWin = newHandCodes.isEmpty;
    final nextRankIndex = (claimedRank.index2 + 1) % 13;

    final batch = _db.batch();

    // Update hand
    batch.set(
      _db.collection('rooms').doc(roomId).collection('hands').doc(uid),
      {'cards': newHandCodes},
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
      'winnerId': didWin ? uid : null,
      'message': didWin
          ? '🏆 ${myPlayer.username} a gagné !'
          : '${myPlayer.username} a dit : ${selectedCards.length} ${_formatRankFrench(claimedRank, selectedCards.length)}. '
              'Au tour de ${nextPlayer.username} — contester (LIAR!) ou jouer des ${_formatRankFrench(CardRank.values[nextRankIndex], 2)}.',
    });

    await batch.commit();
  }

  /// Calls LIAR on the last play. Resolves the challenge.
  Future<void> callLiar({
    required String roomId,
    required GameRoom room,
    String? actingUid,
    String? actingUsername,
  }) async {
    final uid = actingUid ?? _uid;
    final username = actingUsername ?? _username;

    if (room.lastPlay == null) throw Exception('No play to challenge!');
    if (room.lastPlay!.uid == uid) throw Exception('You cannot challenge your own play!');
    if (room.currentTurnUid != uid) throw Exception("Ce n'est pas votre tour de contester !");

    final lastPlay = room.lastPlay!;
    final actualCards = lastPlay.actualCardCodes.map(GameCard.fromCode).toList();

    // Were they lying? (any card not matching the claimed rank)
    final wasLying =
        actualCards.any((c) => c.rank.index2 != lastPlay.claimedRank.index2);

    // The loser picks up all pile cards
    final loserUid = wasLying ? lastPlay.uid : uid;
    final loserUsername = wasLying ? lastPlay.username : username;
    final challengerUsername = username;

    // Get loser's current hand
    final loserHandDoc = await _db
        .collection('rooms')
        .doc(roomId)
        .collection('hands')
        .doc(loserUid)
        .get();
    final loserHandCodes = List<String>.from(loserHandDoc.data()?['cards'] ?? []);

    // Add pile cards to loser's hand (simplified: add `pileCount` face-down cards)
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
          ? '🎯 $challengerUsername a démasqué le mensonge de ${lastPlay.username} ! '
              '$loserUsername ramasse les ${room.pileCount} cartes !'
          : '😮 $challengerUsername s\'est trompé ! '
              '$loserUsername ramasse les ${room.pileCount} cartes !',
    });

    await batch.commit();
  }

  // ── Pass ──────────────────────────────────────────────────────────────────

  /// Current player passes their turn without playing or challenging.
  Future<void> pass({
    required String roomId,
    required GameRoom room,
    String? actingUid,
    String? actingUsername,
  }) async {
    final uid = actingUid ?? _uid;
    final username = actingUsername ?? _username;

    if (room.currentTurnUid != uid) throw Exception('Not your turn!');

    final myIndex = room.players.indexWhere((p) => p.uid == uid);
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
            '✅ Tout le monde a cru ${room.lastPlay!.username} ! La pile est vidée. ${room.lastPlay!.username} rejoue.',
      });
    } else {
      await _db.collection('rooms').doc(roomId).update({
        'currentTurnIndex': nextIndex,
        'consecutivePasses': newPassCount,
        'message':
            '⏭️ $username a passé. Au tour de ${nextPlayer.username} — contester (LIAR!), passer ou jouer des ${_formatRankFrench(room.currentRank, 2)}.',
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

  /// Updates the message in the room document (used for reactions, chat, etc.).
  Future<void> updateRoomMessage(String roomId, String message) async {
    await _db.collection('rooms').doc(roomId).update({'message': message});
  }
}
