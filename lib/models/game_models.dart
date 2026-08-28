/// Core data models for the LIAR card game.

// ── Card ────────────────────────────────────────────────────────────────────

enum CardSuit { spades, hearts, diamonds, clubs }

enum CardRank {
  ace, two, three, four, five, six, seven,
  eight, nine, ten, jack, queen, king,
}

extension CardSuitExt on CardSuit {
  String get symbol {
    switch (this) {
      case CardSuit.spades:   return '♠';
      case CardSuit.hearts:   return '♥';
      case CardSuit.diamonds: return '♦';
      case CardSuit.clubs:    return '♣';
    }
  }
  bool get isRed => this == CardSuit.hearts || this == CardSuit.diamonds;
}

extension CardRankExt on CardRank {
  String get display {
    switch (this) {
      case CardRank.ace:   return 'A';
      case CardRank.two:   return '2';
      case CardRank.three: return '3';
      case CardRank.four:  return '4';
      case CardRank.five:  return '5';
      case CardRank.six:   return '6';
      case CardRank.seven: return '7';
      case CardRank.eight: return '8';
      case CardRank.nine:  return '9';
      case CardRank.ten:   return '10';
      case CardRank.jack:  return 'J';
      case CardRank.queen: return 'Q';
      case CardRank.king:  return 'K';
    }
  }
  int get index2 => CardRank.values.indexOf(this);
}

/// A single playing card identified by a short string, e.g. "AH", "2S", "KD".
class GameCard {
  final CardRank rank;
  final CardSuit suit;

  const GameCard(this.rank, this.suit);

  String get id => '${rank.display}${suit.symbol}';

  /// Encode to Firestore-safe string.
  String toCode() => '${rank.index2.toString().padLeft(2, '0')}${suit.index}';

  static GameCard fromCode(String code) {
    if (code.length >= 3) {
      final rankIdx = int.parse(code.substring(0, 2));
      final suitIdx = int.parse(code[2]);
      return GameCard(CardRank.values[rankIdx], CardSuit.values[suitIdx]);
    }
    final rankIdx = int.parse(code[0]);
    final suitIdx = int.parse(code[1]);
    return GameCard(CardRank.values[rankIdx], CardSuit.values[suitIdx]);
  }

  static List<GameCard> get fullDeck {
    final deck = <GameCard>[];
    for (final suit in CardSuit.values) {
      for (final rank in CardRank.values) {
        deck.add(GameCard(rank, suit));
      }
    }
    return deck;
  }
}

// ── Players ─────────────────────────────────────────────────────────────────

class GamePlayer {
  final String uid;
  final String username;
  final int cardCount;
  final bool isReady;
  final String avatarUrl;

  const GamePlayer({
    required this.uid,
    required this.username,
    required this.cardCount,
    required this.isReady,
    this.avatarUrl = '',
  });

  factory GamePlayer.fromMap(Map<String, dynamic> map) => GamePlayer(
        uid: map['uid'] as String,
        username: map['username'] as String,
        cardCount: (map['cardCount'] as num?)?.toInt() ?? 0,
        isReady: map['isReady'] as bool? ?? false,
        avatarUrl: map['avatarUrl'] as String? ?? '',
      );

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'username': username,
        'cardCount': cardCount,
        'isReady': isReady,
        'avatarUrl': avatarUrl,
      };
}

// ── Last Play ────────────────────────────────────────────────────────────────

class LastPlay {
  final String uid;
  final String username;
  final int count;
  final CardRank claimedRank;
  final List<String> actualCardCodes; // revealed on challenge

  const LastPlay({
    required this.uid,
    required this.username,
    required this.count,
    required this.claimedRank,
    required this.actualCardCodes,
  });

  factory LastPlay.fromMap(Map<String, dynamic> map) => LastPlay(
        uid: map['uid'] as String,
        username: map['username'] as String? ?? '',
        count: (map['count'] as num).toInt(),
        claimedRank: CardRank.values[(map['claimedRank'] as num).toInt()],
        actualCardCodes: List<String>.from(map['actualCards'] ?? []),
      );

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'username': username,
        'count': count,
        'claimedRank': claimedRank.index2,
        'actualCards': actualCardCodes,
      };

  String get label => '$count ${claimedRank.display}${count > 1 ? 's' : ''}';
}

// ── Game Room ────────────────────────────────────────────────────────────────

enum GameStatus { waiting, playing, finished }

class GameRoom {
  final String id;
  final String code;
  final String hostId;
  final GameStatus status;
  final List<GamePlayer> players;
  final int currentTurnIndex;
  final CardRank currentRank;
  final int pileCount;
  final List<String> pileCards;
  final LastPlay? lastPlay;
  final String? winnerId;
  final String? message;
  final int consecutivePasses;
  final bool isComputerRoom;
  final Map<String, dynamic>? lastChallengeResult;

  const GameRoom({
    required this.id,
    required this.code,
    required this.hostId,
    required this.status,
    required this.players,
    required this.currentTurnIndex,
    required this.currentRank,
    required this.pileCount,
    this.pileCards = const [],
    this.lastPlay,
    this.winnerId,
    this.message,
    this.consecutivePasses = 0,
    this.isComputerRoom = false,
    this.lastChallengeResult,
  });

  String get currentTurnUid =>
      players.isNotEmpty ? players[currentTurnIndex % players.length].uid : '';

  factory GameRoom.fromMap(String id, Map<String, dynamic> map) {
    final statusStr = map['status'] as String? ?? 'waiting';
    GameStatus status;
    switch (statusStr) {
      case 'playing':
        status = GameStatus.playing;
        break;
      case 'finished':
        status = GameStatus.finished;
        break;
      default:
        status = GameStatus.waiting;
    }

    final playersRaw = map['players'] as List<dynamic>? ?? [];
    final players = playersRaw
        .map((p) => GamePlayer.fromMap(p as Map<String, dynamic>))
        .toList();

    LastPlay? lastPlay;
    if (map['lastPlay'] != null) {
      lastPlay = LastPlay.fromMap(map['lastPlay'] as Map<String, dynamic>);
    }

    return GameRoom(
      id: id,
      code: map['code'] as String? ?? '',
      hostId: map['hostId'] as String? ?? '',
      status: status,
      players: players,
      currentTurnIndex: (map['currentTurnIndex'] as num?)?.toInt() ?? 0,
      currentRank:
          CardRank.values[(map['currentRank'] as num?)?.toInt() ?? 0],
      pileCount: (map['pileCount'] as num?)?.toInt() ?? 0,
      pileCards: List<String>.from(map['pileCards'] ?? []),
      lastPlay: lastPlay,
      winnerId: map['winnerId'] as String?,
      message: map['message'] as String?,
      consecutivePasses: (map['consecutivePasses'] as num?)?.toInt() ?? 0,
      isComputerRoom: map['isComputerRoom'] as bool? ?? false,
      lastChallengeResult: map['lastChallengeResult'] as Map<String, dynamic>?,
    );
  }
}
