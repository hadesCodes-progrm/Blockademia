import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  // Pre-defined admin accounts with single-digit UIDs
  static final Map<String, Map<String, dynamic>> _adminAccounts = {
    '1': {
      'username': 'admin',
      'uid': '1',
      'metadata': {
        'createdAt': FieldValue.serverTimestamp(),
        'lastPlayed': FieldValue.serverTimestamp(),
      }
    },
    '2': {
      'username': 'admin2',
      'uid': '2',
      'metadata': {
        'createdAt': FieldValue.serverTimestamp(),
        'lastPlayed': FieldValue.serverTimestamp(),
      }
    },
    '3': {
      'username': 'admin3',
      'uid': '3',
      'metadata': {
        'createdAt': FieldValue.serverTimestamp(),
        'lastPlayed': FieldValue.serverTimestamp(),
      }
    },
    '4': {
      'username': 'admin4',
      'uid': '4',
      'metadata': {
        'createdAt': FieldValue.serverTimestamp(),
        'lastPlayed': FieldValue.serverTimestamp(),
      }
    },
  };

  // Save login credentials
  static Future<void> saveLoginCredentials(String username, String uid,
      String userDocId, String firebaseAuthUid) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('username', username);
    await prefs.setString('uid', uid);
    await prefs.setString('userDocId', userDocId);
    await prefs.setString('firebaseAuthUid', firebaseAuthUid);
    await prefs.setBool('isLoggedIn', true);
  }

  // Get saved login credentials
  static Future<Map<String, String>?> getSavedLoginCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final isLoggedIn = prefs.getBool('isLoggedIn') ?? false;

    if (!isLoggedIn) return null;

    return {
      'username': prefs.getString('username') ?? '',
      'uid': prefs.getString('uid') ?? '',
      'userDocId': prefs.getString('userDocId') ?? '',
      'firebaseAuthUid': prefs.getString('firebaseAuthUid') ?? '',
    };
  }

  // Clear login credentials
  static Future<void> clearLoginCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('username');
    await prefs.remove('uid');
    await prefs.remove('userDocId');
    await prefs.remove('firebaseAuthUid');
    await prefs.setBool('isLoggedIn', false);
  }

  // NEW: Check user type (admin or user)
  static Future<String> getUserType(String uid) async {
    // Check predefined admins first
    if (_adminAccounts.containsKey(uid)) return 'admin';

    // Check admins collection
    final adminDoc = await getAdminByUid(uid);
    if (adminDoc != null) return 'admin';

    // Check users collection
    final userDoc = await getUserByUid(uid);
    if (userDoc != null) return 'user';

    return 'unknown';
  }

  // NEW: Universal stats update - routes to correct collection
  static Future<void> updateStats(String uid, int score) async {
    final userType = await getUserType(uid);

    if (userType == 'user') {
      await _updateUserStats(uid, score);
    } else if (userType == 'admin') {
      await _updateAdminStats(uid, score);
    }
  }

  // NEW: Private method for user stats
  static Future<void> _updateUserStats(String uid, int score) async {
    final userDoc = await getUserByUid(uid);
    if (userDoc == null) return;

    final userData = userDoc.data() as Map<String, dynamic>;
    final currentHighScore = userData['highScore'] ?? 0;
    final currentGamesPlayed = userData['gamesPlayed'] ?? 0;

    // Update user with nested metadata
    await userDoc.reference.update({
      'gamesPlayed': currentGamesPlayed + 1,
      'highScore': score > currentHighScore ? score : currentHighScore,
      'metadata.lastPlayed': FieldValue.serverTimestamp(),
    });

    // Save to scores collection (users only)
    await _firestore.collection('scores').add({
      'uid': uid,
      'username': userData['username'],
      'score': score,
      'timestamp': FieldValue.serverTimestamp(),
    });

    print('✅ User score saved to database: $score for user $uid');
  }

  // NEW: Private method for admin stats (no scores collection)
  static Future<void> _updateAdminStats(String uid, int score) async {
    final adminDoc = await getAdminByUid(uid);
    if (adminDoc == null) return;

    final adminData = adminDoc.data() as Map<String, dynamic>;
    final currentHighScore = adminData['highScore'] ?? 0;
    final currentGamesPlayed = adminData['gamesPlayed'] ?? 0;

    // Update admin with nested metadata
    await adminDoc.reference.update({
      'gamesPlayed': currentGamesPlayed + 1,
      'highScore': score > currentHighScore ? score : currentHighScore,
      'metadata.lastPlayed': FieldValue.serverTimestamp(),
    });

    // Admins don't save to scores collection
    print('✅ Admin score updated: $score (not saved to scores collection)');
  }

  // Check if user is admin
  static Future<bool> isAdmin(String username, String uid) async {
    final userType = await getUserType(uid);
    return userType == 'admin';
  }

  // Check if user is a predefined admin (cannot be deleted)
  static bool isPredefinedAdminAccount(String uid) {
    return _adminAccounts.containsKey(uid);
  }

  // Get user document by UID
  static Future<DocumentSnapshot?> getUserByUid(String uid) async {
    try {
      final query = await _firestore
          .collection('users')
          .where('uid', isEqualTo: uid)
          .limit(1)
          .get();

      return query.docs.isNotEmpty ? query.docs.first : null;
    } catch (e) {
      print('Error getting user by UID: $e');
      return null;
    }
  }

  // NEW: Get admin document by UID
  static Future<DocumentSnapshot?> getAdminByUid(String uid) async {
    try {
      final query = await _firestore
          .collection('admins')
          .where('uid', isEqualTo: uid)
          .limit(1)
          .get();

      return query.docs.isNotEmpty ? query.docs.first : null;
    } catch (e) {
      print('Error getting admin by UID: $e');
      return null;
    }
  }

  static Future<DocumentSnapshot?> getUserByFirebaseAuthUid(
      String firebaseAuthUid) async {
    try {
      final query = await _firestore
          .collection('users')
          .where('firebaseAuthUid', isEqualTo: firebaseAuthUid)
          .limit(1)
          .get();

      return query.docs.isNotEmpty ? query.docs.first : null;
    } catch (e) {
      print('Error getting user by Firebase Auth UID: $e');
      return null;
    }
  }

  // Get user document by username
  static Future<DocumentSnapshot?> getUserByUsername(String username) async {
    try {
      final query = await _firestore
          .collection('users')
          .where('username', isEqualTo: username)
          .limit(1)
          .get();

      return query.docs.isNotEmpty ? query.docs.first : null;
    } catch (e) {
      print('Error getting user by username: $e');
      return null;
    }
  }

  // Get user stats
  static Future<Map<String, dynamic>?> getUserStats(String uid) async {
    try {
      final userType = await getUserType(uid);
      DocumentSnapshot? doc;

      if (userType == 'user') {
        doc = await getUserByUid(uid);
      } else if (userType == 'admin') {
        doc = await getAdminByUid(uid);
      }

      if (doc == null) return null;

      final data = doc.data() as Map<String, dynamic>;
      return {
        'highScore': data['highScore'] ?? 0,
        'gamesPlayed': data['gamesPlayed'] ?? 0,
        'isAdmin': userType == 'admin',
      };
    } catch (e) {
      print('Error getting user stats: $e');
      return null;
    }
  }

  // Get all scores from database (users only)
  static Future<List<Map<String, dynamic>>> getAllScores() async {
    try {
      final query = await _firestore
          .collection('scores')
          .orderBy('timestamp', descending: true)
          .get();

      return query.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'uid': data['uid'],
          'username': data['username'],
          'score': data['score'],
          'timestamp': data['timestamp'],
        };
      }).toList();
    } catch (e) {
      print('Error getting all scores: $e');
      return [];
    }
  }

  // Get all users from database
  static Future<List<Map<String, dynamic>>> getAllUsers() async {
    try {
      final query = await _firestore.collection('users').get();

      return query.docs.map((doc) {
        final data = doc.data();
        final metadata = data['metadata'] ?? {};
        return {
          'id': doc.id,
          'uid': data['uid'],
          'username': data['username'],
          'highScore': data['highScore'] ?? 0,
          'gamesPlayed': data['gamesPlayed'] ?? 0,
          'isAdmin': false,
          'createdAt': metadata['createdAt'],
          'lastPlayed': metadata['lastPlayed'],
        };
      }).toList();
    } catch (e) {
      print('Error getting all users: $e');
      return [];
    }
  }

  // NEW: Get all admins from database
  static Future<List<Map<String, dynamic>>> getAllAdmins() async {
    try {
      final query = await _firestore.collection('admins').get();

      return query.docs.map((doc) {
        final data = doc.data();
        final metadata = data['metadata'] ?? {};
        return {
          'id': doc.id,
          'uid': data['uid'],
          'username': data['username'],
          'highScore': data['highScore'] ?? 0,
          'gamesPlayed': data['gamesPlayed'] ?? 0,
          'isAdmin': true,
          'createdAt': metadata['createdAt'],
          'lastPlayed': metadata['lastPlayed'],
        };
      }).toList();
    } catch (e) {
      print('Error getting all admins: $e');
      return [];
    }
  }

  // Handle admin login
  static Future<bool> isPredefinedAdmin(String uid) {
    return Future.value(_adminAccounts.containsKey(uid));
  }

  static Future<Map<String, dynamic>?> getPredefinedAdmin(String uid) {
    return Future.value(_adminAccounts[uid]);
  }

  // DELETE ACCOUNT - WITH ADMIN PROTECTION
  static Future<bool> deleteAccount(String uid, String firebaseAuthUid) async {
    try {
      // Check if trying to delete predefined admin account
      if (isPredefinedAdminAccount(uid)) {
        print('❌ Cannot delete predefined admin account: $uid');
        return false;
      }

      print('🗑️ Starting account deletion...');

      // 1. Delete from Firestore users collection
      final userDoc = await getUserByUid(uid);
      if (userDoc != null) {
        await userDoc.reference.delete();
        print('✅ Firestore user data deleted');
      }

      // 2. Delete user's scores from scores collection
      final scoresQuery = await _firestore
          .collection('scores')
          .where('uid', isEqualTo: uid)
          .get();

      for (final doc in scoresQuery.docs) {
        await doc.reference.delete();
      }
      print('✅ User scores deleted');

      // 3. Delete from Firebase Auth (only if not predefined admin)
      final user = _auth.currentUser;
      if (user != null && !isPredefinedAdminAccount(uid)) {
        await user.delete();
        print('✅ Firebase Auth account deleted');
      }

      // 4. Clear credentials
      await clearLoginCredentials();

      // 5. Sign out
      await _auth.signOut();
      print('✅ Signed out successfully');

      return true;
    } catch (e) {
      print('❌ Error deleting account: $e');
      return false;
    }
  }

  // FIXED LOGOUT - Force reload after sign out
  static Future<void> logout() async {
    try {
      await clearLoginCredentials();
      await _auth.signOut();
      print('✅ Logged out successfully - Auth state should update');

      // Force a small delay to ensure auth state propagates
      await Future.delayed(Duration(milliseconds: 500));
    } catch (e) {
      print('❌ Error logging out: $e');
      rethrow;
    }
  }
}
