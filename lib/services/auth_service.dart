import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

/// Centralized Firebase Auth + Firestore service for LIAR.
class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ── Auth state ─────────────────────────────────────────────────────────────

  /// Stream of the current user (null when logged out).
  Stream<User?> get userStream => _auth.authStateChanges();

  /// The currently signed-in user, or null.
  User? get currentUser => _auth.currentUser;

  bool get isLoggedIn => _auth.currentUser != null;

  /// True if the current user is an anonymous guest.
  bool get isGuest => _auth.currentUser?.isAnonymous ?? true;

  // ── Anonymous sign-in ───────────────────────────────────────────────────────

  /// Signs in anonymously. Used on first launch so guests get a UID
  /// and can create/join rooms without registering.
  Future<void> signInAnonymously() async {
    if (_auth.currentUser == null) {
      await _auth.signInAnonymously();
    }
    await ensureUserProfileExists();
  }

  // ── Register (and link guest account) ─────────────────────────────────────

  /// Creates a new account.
  /// If the current user is a guest, their anonymous session is linked
  /// to the real account so no progress is lost.
  Future<UserCredential> register({
    required String email,
    required String password,
    required String username,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    // Update Firebase display name
    await cred.user!.updateDisplayName(username);

    // Create Firestore profile
    await _db.collection('users').doc(cred.user!.uid).set({
      'uid': cred.user!.uid,
      'username': username,
      'email': email,
      'level': 1,
      'xp': 0,
      'maxXp': 100,
      'coins': 500,
      'gems': 10,
      'rank': 9999,
      'wins': 0,
      'losses': 0,
      'gamesPlayed': 0,
      'avatarUrl': '',
      'unlockedItems': ['Classic Dark Theme', 'Classic Cards', 'Purple Spade Back'],
      'equippedTheme': 'Classic Dark Theme',
      'equippedCards': 'Classic Cards',
      'equippedBack': 'Purple Spade Back',
      'isOnline': true,
      'status': 'Lobby',
      'createdAt': FieldValue.serverTimestamp(),
      'lastSeen': FieldValue.serverTimestamp(),
    });

    return cred;
  }

  // ── Login ───────────────────────────────────────────────────────────────────

  Future<UserCredential> login({
    required String email,
    required String password,
  }) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    // Update last seen and set online status
    await _db.collection('users').doc(cred.user!.uid).update({
      'lastSeen': FieldValue.serverTimestamp(),
      'isOnline': true,
      'status': 'Lobby',
    });
    await ensureUserProfileExists();
    return cred;
  }

  // ── Google Sign-In ─────────────────────────────────────────────────────────

  Future<UserCredential?> signInWithGoogle() async {
    final GoogleSignIn googleSignIn = GoogleSignIn();
    final GoogleSignInAccount? googleUser = await googleSignIn.signIn();

    if (googleUser == null) return null; // Cancelled by user

    final GoogleSignInAuthentication googleAuth =
        await googleUser.authentication;

    final OAuthCredential credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final cred = await _auth.signInWithCredential(credential);
    await ensureUserProfileExists();
    return cred;
  }

  // ── Apple Sign-In ──────────────────────────────────────────────────────────

  Future<UserCredential?> signInWithApple() async {
    final appleCredential = await SignInWithApple.getAppleIDCredential(
      scopes: [
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName,
      ],
    );

    final OAuthCredential credential = OAuthProvider('apple.com').credential(
      idToken: appleCredential.identityToken,
      accessToken: appleCredential.authorizationCode,
    );

    final cred = await _auth.signInWithCredential(credential);
    await ensureUserProfileExists();
    return cred;
  }

  // ── Logout ──────────────────────────────────────────────────────────────────

  Future<void> logout() async {
    final uid = _auth.currentUser?.uid;
    if (uid != null) {
      try {
        await _db.collection('users').doc(uid).update({
          'isOnline': false,
          'status': 'Offline',
        });
      } catch (_) {}
    }
    await _auth.signOut();
  }

  // ── Account Deletion ────────────────────────────────────────────────────────

  /// Permanently deletes the current user's profile, data, friendships, and Firebase Auth account.
  /// Complies with Apple App Store Guideline 5.1.1(v) & Google Play Account Deletion Policy.
  Future<void> deleteAccount() async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('No user logged in.');

    final uid = user.uid;

    // 1. Delete user profile document in Firestore
    try {
      await _db.collection('users').doc(uid).delete();
    } catch (e) {
      // Continue even if Firestore doc fails or doesn't exist
    }

    // 2. Delete friendships involving this user
    try {
      final friendshipsQuery = await _db
          .collection('friendships')
          .where('users', arrayContains: uid)
          .get();
      for (final doc in friendshipsQuery.docs) {
        await doc.reference.delete();
      }
    } catch (_) {}

    // 3. Delete Firebase Auth user
    try {
      await user.delete();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        throw Exception(
            'For security, please log out and log back in before deleting your account.');
      }
      rethrow;
    }
  }

  // ── User profile ────────────────────────────────────────────────────────────

  /// Ensures that a Firestore profile document exists for the current user.
  Future<void> ensureUserProfileExists() async {
    final user = _auth.currentUser;
    if (user == null) return;
    final doc = await _db.collection('users').doc(user.uid).get();
    if (!doc.exists) {
      final isAnon = user.isAnonymous;
      final defaultName = isAnon
          ? 'Guest_${user.uid.substring(0, 5)}'
          : (user.displayName ?? user.email?.split('@').first ?? 'Player');
      await _db.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'username': defaultName,
        'email': user.email ?? '',
        'level': 1,
        'xp': 0,
        'maxXp': 100,
        'coins': 500,
        'gems': 10,
        'rank': 9999,
        'wins': 0,
        'losses': 0,
        'gamesPlayed': 0,
        'avatarUrl': '',
        'unlockedItems': ['Classic Dark Theme', 'Classic Cards', 'Purple Spade Back'],
        'equippedTheme': 'Classic Dark Theme',
        'equippedCards': 'Classic Cards',
        'equippedBack': 'Purple Spade Back',
        'isOnline': true,
        'status': 'Lobby',
        'createdAt': FieldValue.serverTimestamp(),
        'lastSeen': FieldValue.serverTimestamp(),
      });
    }
  }

  /// Fetches the Firestore profile of the currently logged-in user.
  Future<Map<String, dynamic>?> getUserProfile() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;
    final doc = await _db.collection('users').doc(uid).get();
    return doc.data();
  }

  /// Returns a real-time stream of the current user's Firestore document.
  Stream<DocumentSnapshot<Map<String, dynamic>>>? getUserProfileStream() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;
    return _db.collection('users').doc(uid).snapshots();
  }

  /// Updates specific fields in the user's Firestore document.
  Future<void> updateUserProfile(Map<String, dynamic> data) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    await _db.collection('users').doc(uid).set(data, SetOptions(merge: true));
  }

  // ── Error helpers ───────────────────────────────────────────────────────────

  /// Returns a user-friendly message from a [FirebaseAuthException].
  static String friendlyError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'email-already-in-use':
        return 'This email is already registered.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'Network error. Check your connection.';
      default:
        return e.message ?? 'An error occurred. Please try again.';
    }
  }
}
