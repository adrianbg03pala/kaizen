import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/running_record.dart';
import 'package:flutter/foundation.dart';

/// Servicio para guardar y leer carreras en Firebase
class RunningRecordsService {
  static final _db = FirebaseFirestore.instance;

  /// Guardar una carrera completada
  static Future<void> saveRunningRecord(RunningRecord record) async {
    try {
      await _db
          .collection('users')
          .doc(record.uid)
          .collection('running_records')
          .add(record.toFirestore());
    } catch (e) {
      debugPrint('Error guardando carrera: $e');
      rethrow;
    }
  }

  /// Obtener todas las carreras del usuario
  static Future<List<RunningRecord>> getUserRunningRecords(String uid) async {
    try {
      final snapshot = await _db
          .collection('users')
          .doc(uid)
          .collection('running_records')
          .orderBy('completedAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => RunningRecord.fromFirestore(doc.data(), doc.id))
          .toList();
    } catch (e) {
      debugPrint('Error cargando carreras: $e');
      return [];
    }
  }

  /// Obtener estadísticas totales del usuario
  static Future<Map<String, dynamic>> getUserRunningStats(String uid) async {
    try {
      final records = await getUserRunningRecords(uid);

      if (records.isEmpty) {
        return {
          'totalDistance': 0.0,
          'totalTime': 0,
          'totalRuns': 0,
          'averagePace': 0.0,
          'totalCalories': 0,
        };
      }

      final totalDistance =
          records.fold<double>(0, (acc, record) => acc + record.distanceKm);
      final totalTime =
          records.fold<int>(0, (acc, record) => acc + record.totalSeconds);
      final totalCalories =
          records.fold<int>(0, (acc, record) => acc + record.caloriesBurned);
      final averagePace = records.isNotEmpty
          ? records.fold<double>(0,
                  (acc, record) => acc + record.averagePacePerKm) /
              records.length
          : 0.0;

      return {
        'totalDistance': totalDistance,
        'totalTime': totalTime,
        'totalRuns': records.length,
        'averagePace': averagePace,
        'totalCalories': totalCalories,
      };
    } catch (e) {
      debugPrint('Error calculando estadísticas: $e');
      return {};
    }
  }

  /// Obtener última carrera
  static Future<RunningRecord?> getLastRunningRecord(String uid) async {
    try {
      final snapshot = await _db
          .collection('users')
          .doc(uid)
          .collection('running_records')
          .orderBy('completedAt', descending: true)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return null;

      return RunningRecord.fromFirestore(snapshot.docs.first.data(), snapshot.docs.first.id);
    } catch (e) {
      debugPrint('Error cargando última carrera: $e');
      return null;
    }
  }

  /// Borrar TODAS las carreras del usuario
  static Future<void> deleteAllRunningRecords(String uid) async {
    try {
      final snapshot = await _db
          .collection('users')
          .doc(uid)
          .collection('running_records')
          .get();

      // Borrar cada documento
      for (final doc in snapshot.docs) {
        await doc.reference.delete();
      }
    } catch (e) {
      debugPrint('Error borrando historial: $e');
      rethrow;
    }
  }
}
