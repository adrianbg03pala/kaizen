// Contador de pasos diarios.
//
// El sensor de pasos de Android (TYPE_STEP_COUNTER) no cuenta por dias: es
// un contador acumulado desde el ultimo arranque del telefono. Para saber
// cuantos pasos se han dado hoy hay que guardar la lectura del sensor en el
// primer paso del dia y restar.
//
// Ese contador se reinicia a cero cada vez que se apaga el movil, asi que
// hay que detectarlo: si la lectura actual es menor que la marca guardada,
// el telefono se ha reiniciado y la marca ya no vale.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/fechas.dart';

class PasosService {
  static const _claveDia = 'pasos_dia';
  static const _claveMarca = 'pasos_marca';
  static const _claveAcumulado = 'pasos_acumulado';
  static const _clavePasosHoy = 'pasos_hoy';

  /// Objetivo diario por defecto.
  ///
  /// Los 10.000 pasos vienen de una campana publicitaria japonesa de 1965,
  /// no de un estudio: el podometro se llamaba "manpo-kei", literalmente
  /// "medidor de diez mil pasos". La evidencia posterior situa el beneficio
  /// principal entre 7.000 y 8.000, pero se mantiene la cifra por ser la que
  /// usan el resto de aplicaciones y la que el usuario reconoce.
  static const int objetivoPorDefecto = 10000;

  /// Pide el permiso de reconocimiento de actividad.
  ///
  /// En Android 10 y posteriores leer el sensor de pasos exige
  /// ACTIVITY_RECOGNITION. En versiones anteriores no hace falta y el
  /// permiso se concede solo.
  static Future<bool> pedirPermiso() async {
    try {
      final estado = await Permission.activityRecognition.request();
      return estado.isGranted;
    } catch (e) {
      debugPrint('Error pidiendo permiso de actividad: $e');
      return false;
    }
  }

  static Future<bool> tienePermiso() async {
    try {
      return await Permission.activityRecognition.isGranted;
    } catch (_) {
      return false;
    }
  }

  /// Flujo con los pasos dados hoy.
  ///
  /// Emite un valor cada vez que el sensor detecta movimiento. Si el
  /// telefono no tiene sensor, el flujo termina con error y quien lo escuche
  /// debe ocultar la interfaz de pasos.
  static Stream<int> pasosDeHoy() {
    return Pedometer.stepCountStream.asyncMap(_pasosDelDia);
  }

  /// Convierte la lectura acumulada del sensor en pasos de hoy.
  ///
  /// Se guardan tres cosas:
  ///
  ///   - [_claveMarca]: la lectura del sensor cuando empezo el tramo actual.
  ///   - [_claveAcumulado]: los pasos de tramos anteriores del mismo dia,
  ///     que solo crece cuando el movil se reinicia.
  ///   - [_clavePasosHoy]: el total del dia, para poder pintarlo sin
  ///     esperar a que el sensor emita.
  static Future<int> _pasosDelDia(StepCount evento) async {
    final prefs = await SharedPreferences.getInstance();
    final hoy = Fechas.clave(DateTime.now());
    final lectura = evento.steps;

    // Dia nuevo: se empieza a contar desde la lectura actual.
    if (prefs.getString(_claveDia) != hoy) {
      await prefs.setString(_claveDia, hoy);
      await prefs.setInt(_claveMarca, lectura);
      await prefs.setInt(_claveAcumulado, 0);
      await prefs.setInt(_clavePasosHoy, 0);
      return 0;
    }

    var marca = prefs.getInt(_claveMarca);
    var acumulado = prefs.getInt(_claveAcumulado) ?? 0;
    final pasosHoy = prefs.getInt(_clavePasosHoy) ?? 0;

    // Primera lectura del dia tras abrir la aplicacion.
    if (marca == null) {
      marca = lectura;
      await prefs.setInt(_claveMarca, lectura);
    }

    // El movil se ha reiniciado: el contador del sensor vuelve a cero y la
    // marca anterior daria un numero negativo. Se conserva lo que llevabamos
    // y la lectura actual pasa a ser la nueva referencia.
    if (lectura < marca) {
      acumulado = pasosHoy;
      marca = lectura;
      await prefs.setInt(_claveAcumulado, acumulado);
      await prefs.setInt(_claveMarca, lectura);
    }

    final total = acumulado + (lectura - marca);
    await prefs.setInt(_clavePasosHoy, total);
    return total;
  }

  /// Pasos de hoy sin esperar a que el sensor emita.
  ///
  /// El flujo solo emite cuando detecta movimiento, asi que al abrir la
  /// aplicacion estando quieto no llegaria ningun valor y la tarjeta se
  /// quedaria a cero. Esto devuelve lo ultimo que se calculo.
  static Future<int> ultimoValorConocido() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_claveDia) != Fechas.clave(DateTime.now())) return 0;
    return prefs.getInt(_clavePasosHoy) ?? 0;
  }
}
