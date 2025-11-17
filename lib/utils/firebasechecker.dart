import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

class FirebaseChecker {
  /// Returns true if Firebase Firestore is reachable
  static Future<bool> isFirebaseAvailable() async {
    final connectivityResult = await Connectivity().checkConnectivity();
    // ignore: unrelated_type_equality_checks
    if (connectivityResult == ConnectivityResult.none) {
      debugPrint('No internet connection');
      return false;
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection('testConnection')
          .doc('ping')
          .get();

      if (doc.exists) {
        debugPrint('Firebase is reachable');
        return true;
      } else {
        debugPrint('Document does not exist');
        return false;
      }
    } catch (e) {
      debugPrint('Firebase unavailable: $e');
      return false;
    }
  }
}
