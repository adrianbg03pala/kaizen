import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_preferences.dart';
import 'package:flutter/foundation.dart';

/// Servicio para gestionar preferencias del usuario en Firestore
class PreferencesService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const String _collection = 'users';

  /// Guardar preferencias del usuario
  static Future<void> savePreferences(UserPreferences prefs) async {
    try {
      await _db
          .collection(_collection)
          .doc(prefs.uid)
          .set(prefs.toFirestore(), SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error guardando preferencias: $e');
      rethrow;
    }
  }

  /// Obtener preferencias del usuario
  static Future<UserPreferences?> getPreferences(String uid) async {
    try {
      final doc = await _db.collection(_collection).doc(uid).get();
      if (doc.exists) {
        return UserPreferences.fromFirestore(doc.data() as Map<String, dynamic>, uid);
      }
      return null;
    } catch (e) {
      debugPrint('Error obteniendo preferencias: $e');
      return null;
    }
  }

  /// Resetear preferencias (cancelar plan)
  static Future<void> resetPreferences(String uid) async {
    try {
      await _db.collection(_collection).doc(uid).set({
        'trainingType': 'gym',
        'wantsNutrition': false,
        'onboardingCompleted': false,
        'distance': null,
        'daysPerWeekRunning': null,
        'weightKg': null,
        'heightCm': null,
        'age': null,
        'sex': null,
        'nutritionGoal': null,
        'cadenaHabitual': null,
        'activityLevel': null,
        'dailyCalories': null,
        'updatedAt': DateTime.now().toIso8601String(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error reseteando preferencias: $e');
      rethrow;
    }
  }
}
