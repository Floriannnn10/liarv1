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
      'pileCards': [],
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
      'pileCards': [],
      'lastPlay': null,
      'message': 'Au tour de ${room.players[0].username} — Choisissez la carte de départ !',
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
      'pileCards': [],
      'lastPlay': null,
      'winnerId': null,
      'message': 'Au tour de $name — Choisissez la carte de départ !',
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

  String _formatRankEnglish(CardRank rank, int count) {
    if (rank == CardRank.ace) return count > 1 ? 'Aces' : 'Ace';
    if (rank == CardRank.jack) return count > 1 ? 'Jacks' : 'Jack';
    if (rank == CardRank.queen) return count > 1 ? 'Queens' : 'Queen';
    if (rank == CardRank.king) return count > 1 ? 'Kings' : 'King';
    return '${rank.display}${count > 1 ? "s" : ""}';
  }

  int _getNextTurnIndexFromPlayersList(List<Map<String, dynamic>> playersList, int startIndex) {
    int idx = (startIndex + 1) % playersList.length;
    for (int i = 0; i < playersList.length; i++) {
      final p = playersList[idx];
      final cardCount = (p['cardCount'] as num?)?.toInt() ?? 0;
      if (cardCount > 0) {
        return idx;
      }
      idx = (idx + 1) % playersList.length;
    }
    return startIndex;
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

    // Next turn index (skip players with 0 cards)
    final nextIndex = _getNextTurnIndexFromPlayersList(updatedPlayers, myIndex);
    final nextPlayerMap = updatedPlayers[nextIndex];
    final nextPlayerUsername = nextPlayerMap['username'] as String;

    // Check game over condition: game is over only if 1 or 0 players have cards left
    final activePlayersCount = updatedPlayers.where((p) => (p['cardCount'] as num) > 0).length;
    final isGameOver = activePlayersCount <= 1;
    
    // In French Menteur: the target rank remains the same throughout the round!
    // It only gets set by the player starting the round (when lastPlay is null).
    final newRankIndex = room.lastPlay == null ? claimedRank.index2 : room.currentRank.index2;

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
      'pileCards': FieldValue.arrayUnion(selectedCodes),
      'currentTurnIndex': nextIndex,
      'currentRank': newRankIndex,
      'consecutivePasses': 0,
      'status': isGameOver ? 'finished' : 'playing',
      'winnerId': isGameOver ? uid : null,
      'message': isGameOver
          ? '🏆 ${myPlayer.username} has won!'
          : '${myPlayer.username} claimed: ${selectedCards.length} ${_formatRankEnglish(CardRank.values[newRankIndex], selectedCards.length)}. '
              'Next turn: $nextPlayerUsername — challenge (LIAR!), pass, or play ${_formatRankEnglish(CardRank.values[newRankIndex], 2)}.',
    });

    await batch.commit();

    if (isGameOver) {
      _updateStatsForWinnerAndLosers(room, uid);
    }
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

    // Add pile cards to loser's hand (uses actual cards played, fallbacks to random if empty)
    final List<String> extraCards;
    if (room.pileCards.isNotEmpty) {
      extraCards = room.pileCards;
    } else {
      final rng = Random();
      final deck = GameCard.fullDeck;
      extraCards = List.generate(
        room.pileCount,
        (_) => deck[rng.nextInt(deck.length)].toCode(),
      );
    }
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

    // Next turn: winner plays next (but if the winner has 0 cards, skip to next player with cards)
    final winnerUid = wasLying ? uid : lastPlay.uid;
    final winnerIndex = room.players.indexWhere((p) => p.uid == winnerUid);

    // Find if game is over
    final activePlayersCount = updatedPlayers.where((p) => (p['cardCount'] as num) > 0).length;
    final isGameOver = activePlayersCount <= 1;

    // Get the actual index for the next turn
    int nextTurnIndex = winnerIndex;
    final winnerPlayerMap = updatedPlayers[winnerIndex];
    if ((winnerPlayerMap['cardCount'] as num) == 0 && !isGameOver) {
      // Find the next player after winner who has cards
      nextTurnIndex = _getNextTurnIndexFromPlayersList(updatedPlayers, winnerIndex);
    }

    final challengeResult = {
      'challengerUid': uid,
      'challengerUsername': challengerUsername,
      'challengedUid': lastPlay.uid,
      'challengedUsername': lastPlay.username,
      'wasLying': wasLying,
      'claimedRank': lastPlay.claimedRank.index2,
      'actualCardCodes': lastPlay.actualCardCodes,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };

    batch.update(_db.collection('rooms').doc(roomId), {
      'players': updatedPlayers,
      'pileCount': 0,
      'pileCards': [],
      'lastPlay': null,
      'currentTurnIndex': nextTurnIndex,
      'currentRank': 0,
      'consecutivePasses': 0,
      'status': isGameOver ? 'finished' : 'playing',
      'winnerId': isGameOver ? winnerUid : null,
      'lastChallengeResult': challengeResult,
      'message': wasLying
          ? '🎯 $challengerUsername exposed ${lastPlay.username}\'s lie! $loserUsername collects the ${room.pileCount} cards!'
          : '😮 $challengerUsername was wrong! $loserUsername collects the ${room.pileCount} cards!',
    });

    await batch.commit();

    if (isGameOver) {
      _updateStatsForWinnerAndLosers(room, winnerUid);
    }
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
    final playersMapList = room.players.map((p) => p.toMap()).toList();
    final nextIndex = _getNextTurnIndexFromPlayersList(playersMapList, myIndex);
    final nextPlayer = room.players[nextIndex];

    // Track consecutive passes — if everyone has passed in a round,
    // the pile is cleared and the last player who played starts fresh.
    final newPassCount = (room.consecutivePasses) + 1;
    final activePlayersCount = room.players.where((p) => p.cardCount > 0).length;
    final allPassed = newPassCount >= activePlayersCount && room.lastPlay != null;

    if (allPassed) {
      // Everyone believed the last play — clear the pile, last player starts
      final lastPlayerIndex =
          room.players.indexWhere((p) => p.uid == room.lastPlay!.uid);
      await _db.collection('rooms').doc(roomId).update({
        'currentTurnIndex': lastPlayerIndex,
        'lastPlay': null,
        'pileCount': 0,
        'pileCards': [],
        'consecutivePasses': 0,
        'currentRank': 0,
        'message':
            '✅ Everyone believed ${room.lastPlay!.username}! The pile is cleared. ${room.lastPlay!.username} plays next.',
      });
    } else {
      await _db.collection('rooms').doc(roomId).update({
        'currentTurnIndex': nextIndex,
        'consecutivePasses': newPassCount,
        'message':
            '⏭️ $username passed. Next turn: ${nextPlayer.username} — challenge (LIAR!), pass, or play ${_formatRankEnglish(room.currentRank, 2)}.',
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

  Future<void> _updateStatsForPlayer(String playerUid, {required bool won}) async {
    final userDocRef = _db.collection('users').doc(playerUid);
    try {
      await _db.runTransaction((transaction) async {
        final snapshot = await transaction.get(userDocRef);
        if (!snapshot.exists) return;
        final data = snapshot.data()!;
        final gamesPlayed = (data['gamesPlayed'] as num?)?.toInt() ?? 0;
        final wins = (data['wins'] as num?)?.toInt() ?? 0;
        final losses = (data['losses'] as num?)?.toInt() ?? 0;
        final coins = (data['coins'] as num?)?.toInt() ?? 0;
        final gems = (data['gems'] as num?)?.toInt() ?? 0;
        final level = (data['level'] as num?)?.toInt() ?? 1;
        final xp = (data['xp'] as num?)?.toInt() ?? 0;
        final maxXp = (data['maxXp'] as num?)?.toInt() ?? 100;

        final newGamesPlayed = gamesPlayed + 1;
        int newWins = wins;
        int newLosses = losses;
        int newCoins = coins;
        int newGems = gems;
        int newXp = xp;
        int newLevel = level;
        int newMaxXp = maxXp;

        if (won) {
          newWins++;
          newCoins += 100;
          newGems += 2;
          newXp += 50;
        } else {
          newLosses++;
          newCoins += 20;
          newXp += 10;
        }

        while (newXp >= newMaxXp) {
          newXp -= newMaxXp;
          newLevel++;
          newMaxXp = newLevel * 100;
          newCoins += 50;
        }

        transaction.update(userDocRef, {
          'gamesPlayed': newGamesPlayed,
          'wins': newWins,
          'losses': newLosses,
          'coins': newCoins,
          'gems': newGems,
          'xp': newXp,
          'level': newLevel,
          'maxXp': newMaxXp,
        });
      });
    } catch (e) {
      print('Error updating player stats: $e');
    }
  }

  void _updateStatsForWinnerAndLosers(GameRoom room, String winnerUid) {
    for (final p in room.players) {
      if (!p.uid.startsWith('computer_')) {
        _updateStatsForPlayer(p.uid, won: p.uid == winnerUid);
      }
    }
  }
}
