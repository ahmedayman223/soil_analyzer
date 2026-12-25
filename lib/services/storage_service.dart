import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class StorageService {
  static const String _userKey = 'smart_sand_user';

  // ================= FIREBASE USER =================

  static Future<Map<String, dynamic>?> getCurrentUserData() async {
    try {
      User? user = FirebaseAuth.instance.currentUser;

      if (user != null) {
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (userDoc.exists) {
          return {
            'id': user.uid,
            'name': userDoc['name'] ?? 'المستخدم',
            'email': user.email ?? '',
            'phone': userDoc['phone'] ?? '',
            'analysisCount': userDoc['analysisCount'] ?? 0,
          };
        }
      }

      return null;
    } catch (e) {
      print('Error getting user data: $e');
      return null;
    }
  }

  static Future<void> saveUserToFirebase(
    String userId,
    String name,
    String email,
    String phone,
  ) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(userId).set({
        'uid': userId,
        'name': name,
        'email': email,
        'phone': phone,
        'analysisCount': 0,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      print('Error saving user: $e');
    }
  }

  static Future<void> logoutFromFirebase() async {
    await FirebaseAuth.instance.signOut();
  }

  // ================= ANALYSIS COUNT =================

  static Future<void> incrementAnalysisCount(String userId) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(userId).set({
        'analysisCount': FieldValue.increment(1),
      }, SetOptions(merge: true));
    } catch (e) {
      print('Error incrementing analysis count: $e');
    }
  }

  static Future<int> getAnalysisCount(String userId) async {
    try {
      DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      if (!doc.exists) return 0;

      return doc['analysisCount'] ?? 0;
    } catch (e) {
      print('Error getting analysis count: $e');
      return 0;
    }
  }

  // ================= USER LOCAL =================

  static Future<void> saveUserLocally(
    String userId,
    String name,
    String email,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      _userKey,
      jsonEncode({'id': userId, 'name': name, 'email': email}),
    );
  }

  static Future<Map<String, dynamic>?> getUserLocally() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_userKey);

    if (data == null) return null;

    return jsonDecode(data);
  }

  static Future<void> clearUserLocally() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userKey);
  }

  // ================= CLEAR ALL =================

  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
