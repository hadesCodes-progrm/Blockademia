import 'package:cloud_firestore/cloud_firestore.dart';

class SurveyService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collectionName = 'grammar_survey';

  static Future<void> submitSurveyResponse({
    required String uid,
    required String username,
    required bool isEffective,
  }) async {
    try {
      await _firestore.collection(_collectionName).add({
        'uid': uid,
        'username': username,
        'isEffective': isEffective,
        'timestamp': FieldValue.serverTimestamp(),
        'platform': 'mobile',
      });
      print('✅ Survey response submitted for $username: $isEffective');
    } catch (e) {
      print('❌ Error submitting survey: $e');
    }
  }

  static Future<Map<String, dynamic>> getSurveyStats() async {
    try {
      final snapshot = await _firestore.collection(_collectionName).get();
      final responses = snapshot.docs;

      int yesCount = responses
          .where((doc) => doc['isEffective'] == true)
          .length;
      int noCount = responses
          .where((doc) => doc['isEffective'] == false)
          .length;
      int total = responses.length;

      // Get all responses with user details
      List<Map<String, dynamic>> allResponses = responses.map((doc) {
        return {
          'username': doc['username'],
          'uid': doc['uid'],
          'answer': doc['isEffective'] ? 'Y' : 'N',
          'timestamp': doc['timestamp'],
        };
      }).toList();

      return {
        'yesCount': yesCount,
        'noCount': noCount,
        'total': total,
        'yesPercentage': total > 0 ? (yesCount / total * 100).round() : 0,
        'noPercentage': total > 0 ? (noCount / total * 100).round() : 0,
        'allResponses': allResponses,
      };
    } catch (e) {
      print('❌ Error getting survey stats: $e');
      return {
        'yesCount': 0,
        'noCount': 0,
        'total': 0,
        'yesPercentage': 0,
        'noPercentage': 0,
        'allResponses': [],
      };
    }
  }

  // Check if user has already submitted a survey
  static Future<bool> hasUserSubmittedSurvey(String uid) async {
    try {
      final snapshot = await _firestore
          .collection(_collectionName)
          .where('uid', isEqualTo: uid)
          .limit(1)
          .get();

      return snapshot.docs.isNotEmpty;
    } catch (e) {
      print('❌ Error checking survey submission: $e');
      return false;
    }
  }
}
