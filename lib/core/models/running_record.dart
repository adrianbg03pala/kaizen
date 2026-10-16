/// Registro de una carrera completada
class RunningRecord {
  final String id; // Document ID en Firebase
  final String uid; // User ID
  final double distanceKm;
  final int totalSeconds; // Tiempo total en segundos
  final double averagePacePerKm; // Ritmo promedio (minutos/km)
  final int caloriesBurned;
  final DateTime completedAt;
  final String? planType; // '5k' o '10k'

  RunningRecord({
    required this.id,
    required this.uid,
    required this.distanceKm,
    required this.totalSeconds,
    required this.averagePacePerKm,
    required this.caloriesBurned,
    required this.completedAt,
    this.planType,
  });

  /// Convertir a Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'uid': uid,
      'distanceKm': distanceKm,
      'totalSeconds': totalSeconds,
      'averagePacePerKm': averagePacePerKm,
      'caloriesBurned': caloriesBurned,
      'completedAt': completedAt.toIso8601String(),
      'planType': planType,
    };
  }

  /// Crear desde Firestore
  factory RunningRecord.fromFirestore(Map<String, dynamic> data, String id) {
    return RunningRecord(
      id: id,
      uid: data['uid'] ?? '',
      distanceKm: (data['distanceKm'] ?? 0).toDouble(),
      totalSeconds: data['totalSeconds'] ?? 0,
      averagePacePerKm: (data['averagePacePerKm'] ?? 0).toDouble(),
      caloriesBurned: data['caloriesBurned'] ?? 0,
      completedAt: DateTime.parse(data['completedAt'] ?? DateTime.now().toIso8601String()),
      planType: data['planType'],
    );
  }

  /// Formato legible del tiempo
  String get formattedTime {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  /// Formato legible del ritmo
  String get formattedPace {
    final minutes = averagePacePerKm.toInt();
    final seconds = ((averagePacePerKm - minutes) * 60).toInt();
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}/km';
  }
}
