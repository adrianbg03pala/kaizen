import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/set_log.dart';
import 'package:flutter/foundation.dart';

/// Guarda y consulta las series realizadas: peso, repeticiones y récords.
class SetLogService {
  static final _db = FirebaseFirestore.instance;

  static CollectionReference<Map<String, dynamic>> _logs(String uid) =>
      _db.collection('users').doc(uid).collection('set_logs');

  static CollectionReference<Map<String, dynamic>> _records(String uid) =>
      _db.collection('users').doc(uid).collection('exercise_records');

  static String _clave(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  // ==========================================================
  //  GUARDAR
  // ==========================================================

  /// Guarda todas las series de una sesión de una vez y actualiza los
  /// récords. Devuelve las marcas batidas por ejercicio.
  static Future<Map<String, List<TipoRecord>>> guardarSesion(
    String uid,
    List<SetLog> series,
  ) async {
    final batidos = <String, List<TipoRecord>>{};
    if (series.isEmpty) return batidos;

    // 1) Escribir las series
    final batch = _db.batch();
    for (final s in series) {
      batch.set(_logs(uid).doc(), s.toFirestore());
    }
    await batch.commit();

    // 2) Actualizar récords ejercicio por ejercicio
    final porEjercicio = <String, List<SetLog>>{};
    for (final s in series) {
      porEjercicio.putIfAbsent(s.exerciseId, () => []).add(s);
    }

    for (final entrada in porEjercicio.entries) {
      try {
        final doc = await _records(uid).doc(entrada.key).get();
        var record = doc.exists
            ? ExerciseRecord.fromFirestore(doc.data()!, entrada.key)
            : ExerciseRecord.vacio(
                entrada.key, entrada.value.first.exerciseName);

        final marcas = <TipoRecord>{};
        for (final s in entrada.value) {
          if (s.peso <= 0 && s.reps <= 0) continue;
          final (nuevo, rotos) = record.aplicar(s);
          record = nuevo;
          marcas.addAll(rotos);
        }

        // Un ejercicio nuevo no cuenta como récord: todo sería récord
        if (doc.exists && marcas.isNotEmpty) {
          batidos[entrada.key] = marcas.toList();
        }

        await _records(uid).doc(entrada.key).set(record.toFirestore());
      } catch (e) {
        debugPrint('Error actualizando récord de ${entrada.key}: $e');
      }
    }

    return batidos;
  }

  // ==========================================================
  //  CONSULTAR
  // ==========================================================

  /// Series del último día en que se hizo este ejercicio.
  /// Es lo que se usa para autorrellenar la sesión de hoy.
  static Future<List<SetLog>> ultimaSesion(
    String uid,
    String exerciseId, {
    DateTime? antesDe,
  }) async {
    try {
      final snap = await _logs(uid)
          .where('exerciseId', isEqualTo: exerciseId)
          .get();

      if (snap.docs.isEmpty) return [];

      var todas = snap.docs
          .map((d) => SetLog.fromFirestore(d.data(), d.id))
          .toList();

      if (antesDe != null) {
        final corte =
            DateTime(antesDe.year, antesDe.month, antesDe.day);
        todas = todas.where((s) => s.fecha.isBefore(corte)).toList();
      }
      if (todas.isEmpty) return [];

      todas.sort((a, b) => b.fecha.compareTo(a.fecha));
      final ultimoDia = todas.first.dia;

      final series = todas.where((s) => s.dia == ultimoDia).toList()
        ..sort((a, b) => a.serie.compareTo(b.serie));
      return series;
    } catch (e) {
      debugPrint('Error leyendo última sesión: $e');
      return [];
    }
  }

  /// Autorrelleno para varios ejercicios de golpe (una sola pasada).
  static Future<Map<String, List<SetLog>>> ultimasSesiones(
    String uid,
    List<String> exerciseIds,
  ) async {
    final resultado = <String, List<SetLog>>{};
    if (exerciseIds.isEmpty) return resultado;

    try {
      // Firestore limita whereIn a 30 valores por consulta
      final todas = <SetLog>[];
      for (var i = 0; i < exerciseIds.length; i += 30) {
        final trozo = exerciseIds.skip(i).take(30).toList();
        final snap =
            await _logs(uid).where('exerciseId', whereIn: trozo).get();
        todas.addAll(
            snap.docs.map((d) => SetLog.fromFirestore(d.data(), d.id)));
      }

      final porEjercicio = <String, List<SetLog>>{};
      for (final s in todas) {
        porEjercicio.putIfAbsent(s.exerciseId, () => []).add(s);
      }

      for (final e in porEjercicio.entries) {
        final lista = e.value..sort((a, b) => b.fecha.compareTo(a.fecha));
        final ultimoDia = lista.first.dia;
        resultado[e.key] = lista.where((s) => s.dia == ultimoDia).toList()
          ..sort((a, b) => a.serie.compareTo(b.serie));
      }
    } catch (e) {
      debugPrint('Error leyendo autorrelleno: $e');
    }

    return resultado;
  }

  /// Todas las series de un ejercicio, agrupadas por sesión y ordenadas
  /// de la más antigua a la más reciente. Para las gráficas.
  static Future<List<SesionEjercicio>> historialEjercicio(
    String uid,
    String exerciseId,
  ) async {
    try {
      final snap =
          await _logs(uid).where('exerciseId', isEqualTo: exerciseId).get();

      final porDia = <String, List<SetLog>>{};
      for (final d in snap.docs) {
        final s = SetLog.fromFirestore(d.data(), d.id);
        porDia.putIfAbsent(s.dia, () => []).add(s);
      }

      final sesiones = porDia.entries.map((e) {
        final series = e.value..sort((a, b) => a.serie.compareTo(b.serie));
        return SesionEjercicio(
          exerciseId: exerciseId,
          fecha: series.first.fecha,
          series: series,
        );
      }).toList()
        ..sort((a, b) => a.fecha.compareTo(b.fecha));

      return sesiones;
    } catch (e) {
      debugPrint('Error leyendo historial: $e');
      return [];
    }
  }

  /// Todos los récords del usuario
  static Future<List<ExerciseRecord>> records(String uid) async {
    try {
      final snap = await _records(uid).get();
      final lista = snap.docs
          .map((d) => ExerciseRecord.fromFirestore(d.data(), d.id))
          .toList();
      lista.sort((a, b) => b.actualizado.compareTo(a.actualizado));
      return lista;
    } catch (e) {
      debugPrint('Error leyendo récords: $e');
      return [];
    }
  }

  /// Volumen total levantado (kg) en los últimos [dias].
  ///
  /// Se limita por fecha para no leer todo el histórico en cada pantalla:
  /// Firestore factura por documento leído.
  static Future<double> volumenTotal(String uid, {int dias = 365}) async {
    try {
      final desde = _clave(DateTime.now().subtract(Duration(days: dias)));
      final snap =
          await _logs(uid).where('dia', isGreaterThanOrEqualTo: desde).get();
      return snap.docs.fold<double>(0, (s, d) {
        final peso = (d.data()['peso'] as num?)?.toDouble() ?? 0;
        final reps = (d.data()['reps'] as num?)?.toInt() ?? 0;
        return s + peso * reps;
      });
    } catch (e) {
      return 0;
    }
  }

  /// Volumen por grupo muscular en los últimos [dias] días.
  /// Necesita el mapa exerciseId -> músculo principal.
  static Future<Map<String, double>> volumenPorMusculo(
    String uid,
    Map<String, String> musculoDe, {
    int dias = 7,
  }) async {
    final resultado = <String, double>{};
    try {
      final desde = _clave(DateTime.now().subtract(Duration(days: dias)));
      final snap =
          await _logs(uid).where('dia', isGreaterThanOrEqualTo: desde).get();

      for (final d in snap.docs) {
        final s = SetLog.fromFirestore(d.data(), d.id);
        final m = musculoDe[s.exerciseId];
        if (m == null) continue;
        resultado[m] = (resultado[m] ?? 0) + s.volumen;
      }
    } catch (e) {
      debugPrint('Error calculando volumen: $e');
    }
    return resultado;
  }

  /// Series por grupo muscular en los últimos [dias] días.
  /// Es la métrica que usan los entrenadores para controlar el volumen.
  static Future<Map<String, int>> seriesPorMusculo(
    String uid,
    Map<String, String> musculoDe, {
    int dias = 7,
  }) async {
    final resultado = <String, int>{};
    try {
      final desde = _clave(DateTime.now().subtract(Duration(days: dias)));
      final snap =
          await _logs(uid).where('dia', isGreaterThanOrEqualTo: desde).get();

      for (final d in snap.docs) {
        final s = SetLog.fromFirestore(d.data(), d.id);
        final m = musculoDe[s.exerciseId];
        if (m == null) continue;
        resultado[m] = (resultado[m] ?? 0) + 1;
      }
    } catch (e) {
      debugPrint('Error calculando series: $e');
    }
    return resultado;
  }

  // ==========================================================
  //  BORRAR
  // ==========================================================
  static Future<void> borrarTodo(String uid) async {
    for (final col in [_logs(uid), _records(uid)]) {
      try {
        final snap = await col.get();
        for (final doc in snap.docs) {
          await doc.reference.delete();
        }
      } catch (e) {
        debugPrint('Error borrando registros: $e');
      }
    }
  }
}
