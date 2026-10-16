// Historico diario de pasos en Firestore.
//
// El servicio del sensor calcula los pasos del dia en el propio movil; esto
// solo se encarga de conservarlos para poder pintar la evolucion semanal
// junto a la del peso.
//
// Se escribe un documento por dia, con la fecha como identificador, de modo
// que las actualizaciones a lo largo de la jornada sobrescriben el mismo
// documento en vez de crear uno nuevo cada vez.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../utils/fechas.dart';

/// Pasos de un dia concreto.
class RegistroPasos {
  final DateTime fecha;
  final int pasos;

  const RegistroPasos({required this.fecha, required this.pasos});

  String get dia => Fechas.clave(fecha);
}

class PasosHistoricoService {
  static final _db = FirebaseFirestore.instance;

  static CollectionReference<Map<String, dynamic>> _col(String uid) =>
      _db.collection('users').doc(uid).collection('pasos_log');

  /// Ultimo valor guardado y cuando se guardo.
  static int _ultimoGuardado = -1;
  static DateTime? _ultimaEscritura;

  /// Pasos minimos de diferencia para molestarse en escribir.
  static const int _saltoMinimo = 250;

  /// Tiempo minimo entre escrituras.
  static const Duration _esperaMinima = Duration(minutes: 5);

  /// Guarda los pasos de hoy.
  ///
  /// El sensor emite varias veces por minuto mientras se anda. Escribir en
  /// cada emision gastaria la cuota diaria de Firestore en un paseo, asi que
  /// se limita por dos vias: solo si la cifra ha cambiado de forma
  /// apreciable y solo si ha pasado un rato desde la ultima escritura.
  ///
  /// Con 10.000 pasos al dia salen unas 40 escrituras, frente a las 20.000
  /// que permite el plan gratuito. El dato que se muestra en pantalla es
  /// siempre el del sensor, asi que espaciar el guardado no lo retrasa: solo
  /// afecta a la precision del historico, donde no importa.
  ///
  /// [forzar] salta ambos limites. Se usa al cerrar la pantalla para no
  /// perder los ultimos pasos del tramo.
  static Future<void> guardarHoy(String uid, int pasos,
      {bool forzar = false}) async {
    if (!forzar) {
      if ((pasos - _ultimoGuardado).abs() < _saltoMinimo) return;
      final ultima = _ultimaEscritura;
      if (ultima != null &&
          DateTime.now().difference(ultima) < _esperaMinima) {
        return;
      }
    }
    if (pasos == _ultimoGuardado) return;

    _ultimoGuardado = pasos;
    _ultimaEscritura = DateTime.now();

    final hoy = Fechas.clave(DateTime.now());
    try {
      await _col(uid).doc(hoy).set({
        'dia': hoy,
        'pasos': pasos,
        'actualizado': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      debugPrint('Error guardando los pasos: $e');
    }
  }

  /// Pasos de los ultimos [dias] dias, del mas antiguo al mas reciente.
  static Future<List<RegistroPasos>> historico(String uid,
      {int dias = 30}) async {
    try {
      final desde =
          Fechas.clave(DateTime.now().subtract(Duration(days: dias)));
      final snap = await _col(uid)
          .where('dia', isGreaterThanOrEqualTo: desde)
          .get();

      final lista = snap.docs
          .map((d) => RegistroPasos(
                fecha: DateTime.parse(d.id),
                pasos: (d.data()['pasos'] as num?)?.toInt() ?? 0,
              ))
          .toList()
        ..sort((a, b) => a.fecha.compareTo(b.fecha));

      return lista;
    } catch (e) {
      debugPrint('Error leyendo el historico de pasos: $e');
      return [];
    }
  }

  static Future<void> borrarTodo(String uid) async {
    try {
      final snap = await _col(uid).get();
      final batch = _db.batch();
      for (final d in snap.docs) {
        batch.delete(d.reference);
      }
      await batch.commit();
    } catch (e) {
      debugPrint('Error borrando el historico de pasos: $e');
    }
  }
}
