import 'package:cloud_firestore/cloud_firestore.dart';

/// Modelo para representar una actividad de carrera/running
/// Se almacena en Firestore bajo: users/{userId}/runs/{runId}
class RunActivity {
  final String id;
  final String userId;
  final String title;
  final double distanceKm;
  final int durationSeconds;
  final double averagePace; // minutos por km
  final int calories;
  final DateTime createdAt;
  final DateTime? completedAt;
  final List<Map<String, dynamic>> coordinates; // puntos GPS registrados

  RunActivity({
    required this.id,
    required this.userId,
    required this.title,
    required this.distanceKm,
    required this.durationSeconds,
    required this.averagePace,
    required this.calories,
    required this.createdAt,
    this.completedAt,
    this.coordinates = const [],
  });

  /// Crear RunActivity desde datos de Firestore
  factory RunActivity.fromFirestore(Map<String, dynamic> data, String id) {
    return RunActivity(
      id: id,
      userId: data['userId'] ?? '',
      title: data['title'] ?? 'Carrera',
      distanceKm: (data['distanceKm'] ?? 0).toDouble(),
      durationSeconds: data['durationSeconds'] ?? 0,
      averagePace: (data['averagePace'] ?? 0).toDouble(),
      calories: data['calories'] ?? 0,
      createdAt: data['createdAt'] != null
          ? DateTime.parse(data['createdAt'])
          : DateTime.now(),
      completedAt: data['completedAt'] != null
          ? DateTime.parse(data['completedAt'])
          : null,
      coordinates: List<Map<String, dynamic>>.from(data['coordinates'] ?? []),
    );
  }

  /// Convertir a Map para guardar en Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'title': title,
      'distanceKm': distanceKm,
      'durationSeconds': durationSeconds,
      'averagePace': averagePace,
      'calories': calories,
      'createdAt': createdAt.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
      'coordinates': coordinates,
      'timestamp': FieldValue.serverTimestamp(),
    };
  }

  /// Calcular calorías basado en distancia, duración y ritmo
  static int calculateCalories(double distanceKm, int durationSeconds) {
    // Aproximación: ~60 calorías por km a ritmo moderado
    // Ajustado por duración
    double baseCalories = distanceKm * 60;
    double durationMinutes = durationSeconds / 60;

    // Si es muy rápido (ritmo alto), más calorías
    double paceMinutesPerKm = durationMinutes / distanceKm;
    if (paceMinutesPerKm < 5) {
      baseCalories *= 1.3; // +30% para ritmo rápido
    } else if (paceMinutesPerKm > 8) {
      baseCalories *= 0.8; // -20% para ritmo lento
    }

    return baseCalories.toInt();
  }

  /// Calcular ritmo promedio (minutos:segundos por km)
  static double calculateAveragePace(double distanceKm, int durationSeconds) {
    if (distanceKm == 0) return 0;
    return (durationSeconds / 60) / distanceKm;
  }

  /// Formatear duración a formato legible (HH:MM:SS)
  String formatDuration() {
    int hours = durationSeconds ~/ 3600;
    int minutes = (durationSeconds % 3600) ~/ 60;
    int seconds = durationSeconds % 60;

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  /// Formatear ritmo a formato legible (MM:SS/km)
  String formatPace() {
    int minutes = averagePace.toInt();
    int seconds = ((averagePace - minutes) * 60).toInt();
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}/km';
  }

  /// Crear copia con cambios
  RunActivity copyWith({
    String? id,
    String? userId,
    String? title,
    double? distanceKm,
    int? durationSeconds,
    double? averagePace,
    int? calories,
    DateTime? createdAt,
    DateTime? completedAt,
    List<Map<String, dynamic>>? coordinates,
  }) {
    return RunActivity(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      distanceKm: distanceKm ?? this.distanceKm,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      averagePace: averagePace ?? this.averagePace,
      calories: calories ?? this.calories,
      createdAt: createdAt ?? this.createdAt,
      completedAt: completedAt ?? this.completedAt,
      coordinates: coordinates ?? this.coordinates,
    );
  }
}
