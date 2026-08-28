import 'package:cloud_firestore/cloud_firestore.dart';
import 'auth_service.dart';

class ShopService {
  static final ShopService _instance = ShopService._internal();
  factory ShopService() => _instance;
  ShopService._internal();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String get _myUid => AuthService().currentUser?.uid ?? '';

  /// Buy a store item
  Future<void> purchaseItem({
    required String itemName,
    required int price,
    required String currency, // 'coins' or 'gems'
  }) async {
    final uid = _myUid;
    if (uid.isEmpty) throw Exception('User not logged in');

    final userRef = _db.collection('users').doc(uid);

    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(userRef);
      if (!snapshot.exists) {
        throw Exception('User profile not found');
      }

      final userData = snapshot.data()!;
      final int currentCoins = userData['coins'] as int? ?? 0;
      final int currentGems = userData['gems'] as int? ?? 0;
      final List<dynamic> unlockedItems = List.from(userData['unlockedItems'] as List<dynamic>? ?? []);

      if (unlockedItems.contains(itemName)) {
        throw Exception('Item already unlocked');
      }

      if (currency == 'coins') {
        if (currentCoins < price) {
          throw Exception('Not enough coins');
        }
        transaction.update(userRef, {
          'coins': currentCoins - price,
          'unlockedItems': FieldValue.arrayUnion([itemName]),
        });
      } else {
        if (currentGems < price) {
          throw Exception('Not enough gems');
        }
        transaction.update(userRef, {
          'gems': currentGems - price,
          'unlockedItems': FieldValue.arrayUnion([itemName]),
        });
      }
    });
  }

  /// Equip an unlocked item
  Future<void> equipItem({
    required String itemName,
    required String category, // 'themes', 'cards', 'emojis', 'cosmetics'
  }) async {
    final uid = _myUid;
    if (uid.isEmpty) throw Exception('User not logged in');

    final userRef = _db.collection('users').doc(uid);
    final doc = await userRef.get();
    if (!doc.exists) return;

    final unlockedItems = List<String>.from(doc.data()?['unlockedItems'] as List<dynamic>? ?? []);
    if (!unlockedItems.contains(itemName)) {
      throw Exception('You must purchase this item first');
    }

    String fieldName;
    if (category == 'themes') {
      fieldName = 'equippedTheme';
    } else if (category == 'cards') {
      fieldName = 'equippedCards';
    } else if (category == 'emojis') {
      fieldName = 'equippedEmoji';
    } else {
      fieldName = 'equippedBack';
    }

    await userRef.update({fieldName: itemName});
  }
}
