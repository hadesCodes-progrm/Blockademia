// admin_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminService {
  static Future<bool> isAdmin(String username, String uid) async {
    try {
      // Check if the user exists in the 'admin' collection by UID
      final adminDoc =
          await FirebaseFirestore.instance.collection('admin').doc(uid).get();

      // If document exists, user is admin
      if (adminDoc.exists) {
        return true;
      }

      // Optional: Also check by username as fallback
      final adminByUsername = await FirebaseFirestore.instance
          .collection('admin')
          .where('username', isEqualTo: username)
          .limit(1)
          .get();

      return adminByUsername.docs.isNotEmpty;
    } catch (e) {
      print('Error checking admin status: $e');
      return false;
    }
  }

  static Future<List<Map<String, dynamic>>> getAllUsersData() async {
    try {
      final querySnapshot =
          await FirebaseFirestore.instance.collection('users').get();

      return querySnapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'uid': doc.id,
          'username': data['username'] ?? 'No Name',
          'highScore': data['highScore'] ?? 0,
          'gamesPlayed': data['gamesPlayed'] ?? 0,
          'createdAt': data['createdAt']?.toString() ?? 'Unknown',
        };
      }).toList();
    } catch (e) {
      print('Error fetching users data: $e');
      return [];
    }
  }

  // Method to add a new admin (for admin management)
  static Future<bool> addAdmin(String uid, String username) async {
    try {
      await FirebaseFirestore.instance.collection('admin').doc(uid).set({
        'uid': uid,
        'username': username,
        'isAdmin': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (e) {
      print('Error adding admin: $e');
      return false;
    }
  }

  // Method to remove admin privileges
  static Future<bool> removeAdmin(String uid) async {
    try {
      await FirebaseFirestore.instance.collection('admin').doc(uid).delete();
      return true;
    } catch (e) {
      print('Error removing admin: $e');
      return false;
    }
  }

  // Method to get all admins
  static Future<List<Map<String, dynamic>>> getAllAdmins() async {
    try {
      final querySnapshot =
          await FirebaseFirestore.instance.collection('admin').get();

      return querySnapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'uid': doc.id,
          'username': data['username'] ?? 'No Name',
          'createdAt': data['createdAt']?.toString() ?? 'Unknown',
        };
      }).toList();
    } catch (e) {
      print('Error fetching admins: $e');
      return [];
    }
  }
}
