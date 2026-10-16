import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter/foundation.dart';

import '../models/running_phase.dart';

/// Guia por voz de las sesiones de carrera.
///
/// Los avisos se encolan en lugar de pisarse: la cuenta atras del final de
/// una fase y el anuncio de la siguiente llegan seguidos, y si se emitieran
/// con `speak` a secas el segundo cortaria al primero.
class TTSService {
  static final FlutterTts _tts = FlutterTts();
  static bool _iniciado = false;

  static Future<void> initialize() async {
    if (_iniciado) return;
    try {
      await _tts.setLanguage('es-ES');
      await _tts.setSpeechRate(0.5);
      await _tts.setVolume(0.85);
      await _tts.setPitch(0.85);
      await _tts.awaitSpeakCompletion(true);

      // Encolar en vez de interrumpir.
      //
      // En Android el modo por defecto es QUEUE_FLUSH: cada llamada a speak
      // cancela la que estuviera sonando. Con avisos que llegan seguidos
      // —la cuenta atras y el anuncio de la fase siguiente— eso hace que
      // solo se oiga el principio de cada frase. El modo 1 es QUEUE_ADD,
      // que las reproduce una detras de otra.
      await _tts.setQueueMode(1);
      try {
        await _tts.setVoice({'name': 'es-es-x-efe-network', 'locale': 'es-ES'});
      } catch (_) {
        // Si esa voz no esta instalada se usa la del sistema.
      }
      _iniciado = true;
    } catch (e) {
      debugPrint('Error inicializando TTS: $e');
    }
  }

  static Future<void> speak(String texto) async {
    try {
      await initialize();
      await _tts.speak(texto);
    } catch (e) {
      debugPrint('Error en TTS: $e');
    }
  }

  static Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (e) {
      debugPrint('Error deteniendo TTS: $e');
    }
  }

  static Future<void> pause() async {
    try {
      await _tts.pause();
    } catch (e) {
      debugPrint('Error pausando TTS: $e');
    }
  }

  // ==========================================================
  //  AVISOS DE LA SESION
  // ==========================================================

  /// Un numero de la cuenta atras previa al cambio de fase.
  static Future<void> cuentaAtras(int n) => speak('$n');

  /// Anuncia lo que toca hacer. Se dice al empezar cada fase, justo
  /// despues de la cuenta atras.
  static Future<void> anunciarFase(RunningPhase fase) {
    final verbo = fase.tipo == TipoActividad.correr ? 'Corre' : 'Anda';
    return speak('$verbo ${_enPalabras(fase.durationSeconds)}');
  }

  /// Avisa de que se ha llegado a la mitad de la fase.
  static Future<void> mitadDeFase(RunningPhase fase) =>
      speak('Vas por la mitad');

  /// Aviso previo al cambio de fase.
  ///
  /// Se lanza unos segundos antes de la cuenta atras, no a la vez: la frase
  /// tarda unos dos segundos en leerse y, si se solapara con los numeros,
  /// estos irian por detras del reloj.
  static Future<void> preparate(RunningPhase siguiente) {
    final verbo = siguiente.tipo == TipoActividad.correr ? 'correr' : 'andar';
    return speak('Prepárate para $verbo');
  }

  static Future<void> inicioSesion(int totalSegundos) =>
      speak('Empezamos. Sesión de ${_enPalabras(totalSegundos)}');

  static Future<void> finSesion() =>
      speak('Sesión completada. Buen trabajo');

  /// "5 minutos", "1 minuto y 30 segundos", "45 segundos".
  static String _enPalabras(int segundos) {
    final m = segundos ~/ 60;
    final s = segundos % 60;
    if (m == 0) return '$s segundos';
    final texto = m == 1 ? 'un minuto' : '$m minutos';
    if (s == 0) return texto;
    return '$texto y $s segundos';
  }
}
