import 'dart:math';
import '../models/nutrition.dart';
import '../utils/numeros.dart';

/// Resultado del análisis semanal
class AjusteCalorico {
  /// Gasto energético diario estimado a partir de datos reales
  final int gastoEstimado;

  /// Objetivo recomendado para la semana que entra
  final int objetivoNuevo;

  /// Objetivo que había antes
  final int objetivoAnterior;

  /// Cambio de peso en kg por semana (negativo = bajando)
  final double cambioSemanal;

  /// Peso suavizado más reciente
  final double pesoTendencia;

  /// Días con datos suficientes
  final int diasConDatos;

  /// Explicación en lenguaje llano
  final String explicacion;

  /// false cuando no hay datos suficientes para fiarse
  final bool fiable;

  const AjusteCalorico({
    required this.gastoEstimado,
    required this.objetivoNuevo,
    required this.objetivoAnterior,
    required this.cambioSemanal,
    required this.pesoTendencia,
    required this.diasConDatos,
    required this.explicacion,
    required this.fiable,
  });

  int get diferencia => objetivoNuevo - objetivoAnterior;
  bool get haySugerencia => fiable && diferencia.abs() >= 50;
}

/// Motor de calorías adaptativas.
///
/// El problema: las fórmulas como Mifflin-St Jeor dan un gasto *teórico*
/// que se equivoca con facilidad en 200-300 kcal, porque no conocen tu
/// metabolismo, tu actividad real ni lo que de verdad comes.
///
/// La solución: medir. Si sabemos cuánto has comido y cuánto ha cambiado
/// tu peso, podemos despejar tu gasto real usando el balance energético:
///
///   gasto = ingesta media − (cambio de peso × 7700 / días)
///
/// donde 7700 kcal es la energía aproximada de un kilo de tejido corporal
/// (Wishnofsky, 1958). El peso se suaviza antes con una media móvil
/// exponencial, porque el peso diario oscila más de un kilo por agua,
/// glucógeno y contenido intestinal, y ese ruido taparía la señal.
class CaloriasAdaptativas {
  /// Energía de un kilo de tejido corporal
  static const double kcalPorKilo = 7700;

  /// Peso del dato nuevo en la media móvil exponencial.
  /// 0,25 equivale más o menos a una ventana de una semana.
  static const double alfa = 0.25;

  /// Mínimo de días con registro para que el cálculo valga algo
  static const int diasMinimos = 10;

  /// Tope de cambio por semana, para no dar bandazos
  static const int ajusteMaximo = 250;

  // ==========================================================
  //  SUAVIZADO DEL PESO
  // ==========================================================

  /// Media móvil exponencial del peso. Filtra el ruido diario
  /// sin el retraso que introduce una media móvil simple.
  static List<({DateTime fecha, double kg})> tendencia(
    List<WeightLog> pesajes,
  ) {
    if (pesajes.isEmpty) return [];

    final ordenados = List<WeightLog>.from(pesajes)
      ..sort((a, b) => a.fecha.compareTo(b.fecha));

    final salida = <({DateTime fecha, double kg})>[];
    var suavizado = ordenados.first.kg;

    for (final p in ordenados) {
      suavizado = alfa * p.kg + (1 - alfa) * suavizado;
      salida.add((fecha: p.fecha, kg: suavizado));
    }
    return salida;
  }

  /// Cambio de peso en kg por semana, por regresión lineal sobre la
  /// tendencia suavizada. Se usa regresión y no "último menos primero"
  /// porque aprovecha todos los puntos y aguanta mejor un dato raro.
  static double cambioPorSemana(List<({DateTime fecha, double kg})> serie) {
    if (serie.length < 3) return 0;

    final t0 = serie.first.fecha;
    final xs = serie
        .map((p) => p.fecha.difference(t0).inHours / 24.0)
        .toList();
    final ys = serie.map((p) => p.kg).toList();

    final n = xs.length;
    final mediaX = xs.reduce((a, b) => a + b) / n;
    final mediaY = ys.reduce((a, b) => a + b) / n;

    var numerador = 0.0;
    var denominador = 0.0;
    for (var i = 0; i < n; i++) {
      numerador += (xs[i] - mediaX) * (ys[i] - mediaY);
      denominador += pow(xs[i] - mediaX, 2);
    }

    if (denominador == 0) return 0;
    final pendienteDiaria = numerador / denominador;
    return pendienteDiaria * 7;
  }

  // ==========================================================
  //  ANÁLISIS
  // ==========================================================

  /// Estima el gasto real y propone un objetivo nuevo.
  ///
  /// [ingestaPorDia] son las calorías registradas cada día.
  /// [pesajes] son todos los pesos anotados.
  static AjusteCalorico analizar({
    required Map<String, int> ingestaPorDia,
    required List<WeightLog> pesajes,
    required int objetivoActual,
    required String objetivo,
    int ventanaDias = 21,
  }) {
    final corte = DateTime.now().subtract(Duration(days: ventanaDias));

    // --- Días con comida registrada dentro de la ventana ---
    final ingestas = <int>[];
    ingestaPorDia.forEach((dia, kcal) {
      final f = DateTime.tryParse(dia);
      // Un día con menos de 500 kcal es un día que se olvidó de apuntar
      if (f != null && f.isAfter(corte) && kcal >= 500) {
        ingestas.add(kcal);
      }
    });

    final pesosVentana =
        pesajes.where((p) => p.fecha.isAfter(corte)).toList();
    final serie = tendencia(pesosVentana);

    final diasConDatos = ingestas.length;

    // --- ¿Hay datos suficientes? ---
    if (diasConDatos < diasMinimos || serie.length < 3) {
      final faltanDias = max(0, diasMinimos - diasConDatos);
      final faltanPesos = max(0, 3 - serie.length);
      return AjusteCalorico(
        gastoEstimado: objetivoActual,
        objetivoNuevo: objetivoActual,
        objetivoAnterior: objetivoActual,
        cambioSemanal: 0,
        pesoTendencia: serie.isEmpty ? 0 : serie.last.kg,
        diasConDatos: diasConDatos,
        fiable: false,
        explicacion: faltanPesos > 0
            ? 'Necesitamos al menos 3 pesajes para calcular tu tendencia. '
                'Te faltan $faltanPesos.'
            : 'Apunta lo que comes $faltanDias días más y podremos '
                'calcular tu gasto real.',
      );
    }

    // --- Balance energético ---
    final ingestaMedia = ingestas.reduce((a, b) => a + b) / ingestas.length;
    final cambio = cambioPorSemana(serie);

    // gasto = ingesta − energía almacenada (o liberada) al día
    final kcalPorDiaDeCambio = cambio * kcalPorKilo / 7;
    final gasto = (ingestaMedia - kcalPorDiaDeCambio).round();

    // --- Ritmo deseado según el objetivo ---
    // 0,5% del peso corporal por semana es el ritmo que recomienda la
    // literatura para perder grasa conservando músculo.
    final pesoActual = serie.last.kg;
    final ritmoDeseado = switch (objetivo) {
      'perder' => -pesoActual * 0.005,
      'ganar' => pesoActual * 0.0025,
      _ => 0.0,
    };

    final ajusteDiario = ritmoDeseado * kcalPorKilo / 7;
    var nuevo = (gasto + ajusteDiario).round();

    // --- Límites de seguridad ---
    // 1) Suelo: nunca proponer un déficit peligroso.
    //    Se aplica ANTES del tope para que el tope tenga la última
    //    palabra; si no, el suelo podía provocar saltos enormes.
    final sueloSeguro = max(1200, (gasto * 0.75).round());
    if (nuevo < sueloSeguro) nuevo = sueloSeguro;

    // 2) Tope: como mucho 250 kcal de cambio por revisión.
    //    Si hace falta más, se irá acercando semana a semana.
    final cambioPropuesto = nuevo - objetivoActual;
    if (cambioPropuesto.abs() > ajusteMaximo) {
      nuevo = objetivoActual +
          (cambioPropuesto.isNegative ? -ajusteMaximo : ajusteMaximo);
    }

    return AjusteCalorico(
      gastoEstimado: gasto,
      objetivoNuevo: nuevo,
      objetivoAnterior: objetivoActual,
      cambioSemanal: cambio,
      pesoTendencia: pesoActual,
      diasConDatos: diasConDatos,
      fiable: true,
      explicacion: _explicar(
        gasto: gasto,
        cambio: cambio,
        objetivo: objetivo,
        diferencia: nuevo - objetivoActual,
        dias: diasConDatos,
      ),
    );
  }

  static String _explicar({
    required int gasto,
    required double cambio,
    required String objetivo,
    required int diferencia,
    required int dias,
  }) {
    final direccion = cambio.abs() < 0.1
        ? 'tu peso se mantiene estable'
        : cambio < 0
            ? 'estás bajando ${Numeros.dec(cambio.abs(), 2)} kg por semana'
            : 'estás subiendo ${Numeros.dec(cambio, 2)} kg por semana';

    final base = 'Con $dias días de datos, $direccion. '
        'Tu gasto real ronda las $gasto kcal al día';

    if (diferencia.abs() < 50) {
      return '$base, así que tu objetivo actual es correcto.';
    }

    // El motivo se deduce del cambio de peso observado, no del signo de la
    // propuesta. Un objetivo mal estimado de partida puede hacer que se
    // sugiera bajar mientras el peso baja, y afirmar entonces que se está
    // ganando peso contradiría a la frase anterior.
    final bajando = cambio < -0.1;
    final subiendo = cambio > 0.1;

    if (diferencia > 0) {
      final motivo = switch (objetivo) {
        'perder' when bajando => 'Estás bajando más rápido de lo saludable',
        'perder' => 'Tu objetivo estaba por debajo de tu gasto real',
        'ganar' => 'Puedes comer algo más para seguir progresando',
        _ when bajando => 'Estás perdiendo peso sin pretenderlo',
        _ => 'Tu objetivo estaba por debajo de tu gasto real',
      };
      return '$base. $motivo: te sugerimos subir $diferencia kcal.';
    }

    final motivo = switch (objetivo) {
      'perder' => 'Para seguir bajando',
      'ganar' when subiendo => 'Estás ganando peso demasiado rápido',
      'ganar' => 'Tu objetivo estaba por encima de tu gasto real',
      _ when subiendo => 'Estás ganando peso demasiado rápido',
      _ => 'Tu objetivo estaba por encima de tu gasto real',
    };
    return '$base. $motivo, te sugerimos bajar ${diferencia.abs()} kcal.';
  }
}
