import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/completed_session.dart';
import 'package:flutter/foundation.dart';

class CompletedSessionsService {
  static final _db = FirebaseFirestore.instance;

  /// Marcar una sesión como completada
  static Future<void> markSessionCompleted({
    required String uid,
    required String planId,
    required int weekNumber,
    required int sessionNumber,
  }) async {
    try {
      final session = CompletedSession(
        uid: uid,
        planId: planId,
        weekNumber: weekNumber,
        sessionNumber: sessionNumber,
        completedAt: DateTime.now(),
      );

      await _db
          .collection('users')
          .doc(uid)
          .collection('completed_sessions')
          .add(session.toFirestore());

    } catch (e) {
      debugPrint('Error marcando sesión: $e');
      rethrow;
    }
  }

  /// Obtener todas las sesiones completadas del usuario
  static Future<List<CompletedSession>> getUserCompletedSessions(String uid) async {
    try {
      final snapshot = await _db
          .collection('users')
          .doc(uid)
          .collection('completed_sessions')
          .orderBy('completedAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => CompletedSession.fromFirestore(doc.data(), doc.id))
          .toList();
    } catch (e) {
      debugPrint('Error cargando sesiones completadas: $e');
      return [];
    }
  }

  /// Verificar si una sesión específica está completada
  static Future<bool> isSessionCompleted({
    required String uid,
    required String planId,
    required int weekNumber,
    required int sessionNumber,
  }) async {
    try {
      final snapshot = await _db
          .collection('users')
          .doc(uid)
          .collection('completed_sessions')
          .where('planId', isEqualTo: planId)
          .where('weekNumber', isEqualTo: weekNumber)
          .where('sessionNumber', isEqualTo: sessionNumber)
          .get();

      return snapshot.docs.isNotEmpty;
    } catch (e) {
      debugPrint('Error verificando sesión: $e');
      return false;
    }
  }

  /// Borrar todas las sesiones completadas del usuario (cuando cambia plan)
  static Future<void> deleteAllCompletedSessions(String uid) async {
    try {
      final snapshot = await _db
          .collection('users')
          .doc(uid)
          .collection('completed_sessions')
          .get();

      for (final doc in snapshot.docs) {
        await doc.reference.delete();
      }

    } catch (e) {
      debugPrint('Error borrando sesiones completadas: $e');
      rethrow;
    }
  }
}
