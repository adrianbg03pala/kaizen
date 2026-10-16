import 'dart:math';

/// Una serie registrada: el peso y las repeticiones que realmente hiciste.
class SetLog {
  final String id;
  final String exerciseId;
  final String exerciseName;

  /// Número de serie dentro del ejercicio (1, 2, 3…)
  final int serie;
  final double peso;
  final int reps;

  /// Esfuerzo percibido, 6–10. Null si el usuario no lo indicó.
  final double? rpe;

  final DateTime fecha;
  final String? planId;
  final String? dayId;

  SetLog({
    required this.id,
    required this.exerciseId,
    required this.exerciseName,
    required this.serie,
    required this.peso,
    required this.reps,
    this.rpe,
    required this.fecha,
    this.planId,
    this.dayId,
  });

  /// Volumen de la serie en kg (peso × repeticiones)
  double get volumen => peso * reps;

  /// 1RM estimado de esta serie
  double get unaRM => Estimador1RM.estimar(peso, reps);

  /// Clave del día, para agrupar sesiones
  String get dia =>
      '${fecha.year}-${fecha.month.toString().padLeft(2, '0')}-'
      '${fecha.day.toString().padLeft(2, '0')}';

  factory SetLog.fromFirestore(Map<String, dynamic> d, String id) {
    return SetLog(
      id: id,
      exerciseId: (d['exerciseId'] ?? '').toString(),
      exerciseName: (d['exerciseName'] ?? '').toString(),
      serie: (d['serie'] as num?)?.toInt() ?? 1,
      peso: (d['peso'] as num?)?.toDouble() ?? 0,
      reps: (d['reps'] as num?)?.toInt() ?? 0,
      rpe: (d['rpe'] as num?)?.toDouble(),
      fecha: d['fecha'] != null
          ? DateTime.parse(d['fecha'])
          : DateTime.now(),
      planId: d['planId'],
      dayId: d['dayId'],
    );
  }

  Map<String, dynamic> toFirestore() => {
        'exerciseId': exerciseId,
        'exerciseName': exerciseName,
        'serie': serie,
        'peso': peso,
        'reps': reps,
        'rpe': rpe,
        'fecha': fecha.toIso8601String(),
        'dia': dia,
        'planId': planId,
        'dayId': dayId,
      };

  /// "60 × 8"
  String get resumen {
    final p = peso == peso.roundToDouble()
        ? peso.toStringAsFixed(0)
        : peso.toStringAsFixed(1);
    return peso == 0 ? '$reps reps' : '$p × $reps';
  }
}

/// Estimación de una repetición máxima.
///
/// Se promedian dos fórmulas clásicas porque cada una se comporta mejor
/// en un rango distinto de repeticiones:
///   · Epley (1985)    -> 1RM = w · (1 + r/30)
///   · Brzycki (1993)  -> 1RM = w · 36 / (37 - r)
class Estimador1RM {
  static double epley(double peso, int reps) {
    if (reps <= 0 || peso <= 0) return 0;
    if (reps == 1) return peso;
    return peso * (1 + reps / 30.0);
  }

  static double brzycki(double peso, int reps) {
    if (reps <= 0 || peso <= 0) return 0;
    if (reps == 1) return peso;
    if (reps >= 37) return peso * 36 / 1; // fuera de rango útil
    return peso * 36.0 / (37.0 - reps);
  }

  /// Media de ambas. Por encima de 12 repeticiones la estimación pierde
  /// fiabilidad, así que se devuelve igualmente pero conviene avisar.
  static double estimar(double peso, int reps) {
    if (reps <= 0 || peso <= 0) return 0;
    if (reps == 1) return peso;
    return (epley(peso, reps) + brzycki(peso, reps)) / 2;
  }

  static bool esFiable(int reps) => reps > 0 && reps <= 12;

  /// Peso sugerido para un número de repeticiones dado un 1RM.
  static double pesoPara(double unaRM, int reps) {
    if (unaRM <= 0 || reps <= 0) return 0;
    if (reps == 1) return unaRM;
    // Se despeja de Epley
    return unaRM / (1 + reps / 30.0);
  }
}

/// Mejores marcas de un ejercicio
class ExerciseRecord {
  final String exerciseId;
  final String exerciseName;

  /// Peso más alto movido, con las repeticiones a las que se logró
  final double maxPeso;
  final int repsDelMaxPeso;

  /// Mejor 1RM estimado
  final double max1RM;

  /// Mejor volumen en una sola serie (peso × reps)
  final double maxVolumenSerie;

  /// Más repeticiones en una serie
  final int maxReps;

  final DateTime actualizado;

  ExerciseRecord({
    required this.exerciseId,
    required this.exerciseName,
    required this.maxPeso,
    required this.repsDelMaxPeso,
    required this.max1RM,
    required this.maxVolumenSerie,
    required this.maxReps,
    required this.actualizado,
  });

  factory ExerciseRecord.vacio(String id, String nombre) => ExerciseRecord(
        exerciseId: id,
        exerciseName: nombre,
        maxPeso: 0,
        repsDelMaxPeso: 0,
        max1RM: 0,
        maxVolumenSerie: 0,
        maxReps: 0,
        actualizado: DateTime.now(),
      );

  factory ExerciseRecord.fromFirestore(Map<String, dynamic> d, String id) {
    return ExerciseRecord(
      exerciseId: id,
      exerciseName: (d['exerciseName'] ?? '').toString(),
      maxPeso: (d['maxPeso'] as num?)?.toDouble() ?? 0,
      repsDelMaxPeso: (d['repsDelMaxPeso'] as num?)?.toInt() ?? 0,
      max1RM: (d['max1RM'] as num?)?.toDouble() ?? 0,
      maxVolumenSerie: (d['maxVolumenSerie'] as num?)?.toDouble() ?? 0,
      maxReps: (d['maxReps'] as num?)?.toInt() ?? 0,
      actualizado: d['actualizado'] != null
          ? DateTime.parse(d['actualizado'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'exerciseName': exerciseName,
        'maxPeso': maxPeso,
        'repsDelMaxPeso': repsDelMaxPeso,
        'max1RM': max1RM,
        'maxVolumenSerie': maxVolumenSerie,
        'maxReps': maxReps,
        'actualizado': actualizado.toIso8601String(),
      };

  /// Devuelve el récord actualizado y qué marcas se han batido.
  (ExerciseRecord, List<TipoRecord>) aplicar(SetLog serie) {
    final batidos = <TipoRecord>[];

    var nuevoMaxPeso = maxPeso;
    var nuevasReps = repsDelMaxPeso;
    if (serie.peso > maxPeso) {
      nuevoMaxPeso = serie.peso;
      nuevasReps = serie.reps;
      batidos.add(TipoRecord.peso);
    }

    var nuevo1RM = max1RM;
    if (serie.unaRM > max1RM + 0.01) {
      nuevo1RM = serie.unaRM;
      batidos.add(TipoRecord.unaRM);
    }

    var nuevoVolumen = maxVolumenSerie;
    if (serie.volumen > maxVolumenSerie) {
      nuevoVolumen = serie.volumen;
      batidos.add(TipoRecord.volumen);
    }

    var nuevoMaxReps = maxReps;
    if (serie.reps > maxReps) {
      nuevoMaxReps = serie.reps;
      batidos.add(TipoRecord.reps);
    }

    return (
      ExerciseRecord(
        exerciseId: exerciseId,
        exerciseName:
            serie.exerciseName.isEmpty ? exerciseName : serie.exerciseName,
        maxPeso: nuevoMaxPeso,
        repsDelMaxPeso: nuevasReps,
        max1RM: nuevo1RM,
        maxVolumenSerie: nuevoVolumen,
        maxReps: nuevoMaxReps,
        actualizado: DateTime.now(),
      ),
      batidos,
    );
  }
}

enum TipoRecord { peso, unaRM, volumen, reps }

extension TipoRecordTexto on TipoRecord {
  String get etiqueta => switch (this) {
        TipoRecord.peso => 'Más peso',
        TipoRecord.unaRM => 'Mejor 1RM',
        TipoRecord.volumen => 'Más volumen',
        TipoRecord.reps => 'Más reps',
      };
}

/// Resumen de un ejercicio en una sesión concreta
class SesionEjercicio {
  final String exerciseId;
  final DateTime fecha;
  final List<SetLog> series;

  SesionEjercicio({
    required this.exerciseId,
    required this.fecha,
    required this.series,
  });

  double get volumenTotal =>
      series.fold<double>(0, (s, e) => s + e.volumen);

  double get mejor1RM =>
      series.isEmpty ? 0 : series.map((e) => e.unaRM).reduce(max);

  double get pesoMaximo =>
      series.isEmpty ? 0 : series.map((e) => e.peso).reduce(max);
}
