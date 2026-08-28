import 'package:cloud_firestore/cloud_firestore.dart';
import 'auth_service.dart';

class FriendsService {
  static final FriendsService _instance = FriendsService._internal();
  factory FriendsService() => _instance;
  FriendsService._internal();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  
  String get _myUid => AuthService().currentUser?.uid ?? '';

  /// Stream of current friendships (accepted)
  Stream<List<Map<String, dynamic>>> getFriendsStream() {
    final myUid = _myUid;
    if (myUid.isEmpty) return Stream.value([]);

    return _db
        .collection('friendships')
        .where('users', arrayContains: myUid)
        .where('status', isEqualTo: 'accepted')
        .snapshots()
        .asyncMap((snapshot) async {
      final List<Map<String, dynamic>> friendsList = [];
      for (var doc in snapshot.docs) {
        final data = doc.data();
        final List<dynamic> users = data['users'] as List<dynamic>;
        final String friendUid = users.firstWhere((uid) => uid != myUid, orElse: () => '');
        if (friendUid.isNotEmpty) {
          // Fetch the friend's profile details
          final friendDoc = await _db.collection('users').doc(friendUid).get();
          if (friendDoc.exists) {
            final friendData = friendDoc.data()!;
            friendsList.add({
              'uid': friendUid,
              'friendshipDocId': doc.id,
              'name': friendData['username'] ?? 'Unknown',
              'avatarUrl': friendData['avatarUrl'] ?? '',
              'isOnline': friendData['isOnline'] ?? false,
              'status': friendData['status'] ?? 'Offline',
            });
          }
        }
      }
      return friendsList;
    });
  }

  /// Stream of pending incoming requests
  Stream<List<Map<String, dynamic>>> getIncomingRequestsStream() {
    final myUid = _myUid;
    if (myUid.isEmpty) return Stream.value([]);

    return _db
        .collection('friendships')
        .where('users', arrayContains: myUid)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .asyncMap((snapshot) async {
      final List<Map<String, dynamic>> requestsList = [];
      for (var doc in snapshot.docs) {
        final data = doc.data();
        final requesterId = data['requesterId'] as String? ?? '';
        // Only show requests sent by other users
        if (requesterId != myUid) {
          final requesterDoc = await _db.collection('users').doc(requesterId).get();
          if (requesterDoc.exists) {
            final reqData = requesterDoc.data()!;
            requestsList.add({
              'uid': requesterId,
              'friendshipDocId': doc.id,
              'name': reqData['username'] ?? 'Unknown',
              'avatarUrl': reqData['avatarUrl'] ?? '',
            });
          }
        }
      }
      return requestsList;
    });
  }

  /// Send a friend request by searching for username
  Future<void> sendFriendRequest(String username) async {
    final myUid = _myUid;
    if (myUid.isEmpty) throw Exception('User not logged in');

    // Query for the user by username
    final querySnap = await _db
        .collection('users')
        .where('username', isEqualTo: username)
        .limit(1)
        .get();

    if (querySnap.docs.isEmpty) {
      throw Exception('User "$username" not found');
    }

    final targetUid = querySnap.docs.first.id;
    if (targetUid == myUid) {
      throw Exception('You cannot add yourself');
    }

    // Check if friendship already exists
    final check1 = await _db
        .collection('friendships')
        .where('users', isEqualTo: [myUid, targetUid])
        .get();
    final check2 = await _db
        .collection('friendships')
        .where('users', isEqualTo: [targetUid, myUid])
        .get();

    if (check1.docs.isNotEmpty || check2.docs.isNotEmpty) {
      throw Exception('Friendship already exists or request already pending.');
    }

    // Create a new request
    await _db.collection('friendships').add({
      'users': [myUid, targetUid],
      'status': 'pending',
      'requesterId': myUid,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Accept a friend request
  Future<void> acceptFriendRequest(String docId) async {
    await _db.collection('friendships').doc(docId).update({
      'status': 'accepted',
    });
  }

  /// Reject/Delete friendship
  Future<void> removeFriendship(String docId) async {
    await _db.collection('friendships').doc(docId).delete();
  }
}
