import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import '../models/run_activity.dart';
import '../services/gps_service.dart';

/// Estado de la carrera activa
class RunningState {
  final bool isRunning;
  final bool isPaused;
  final int elapsedSeconds;
  final double distanceKm;
  final double currentSpeed; // km/h
  final double averagePace; // min/km
  final int calories;
  final List<Map<String, dynamic>> coordinates;
  final Position? lastPosition;

  RunningState({
    this.isRunning = false,
    this.isPaused = false,
    this.elapsedSeconds = 0,
    this.distanceKm = 0,
    this.currentSpeed = 0,
    this.averagePace = 0,
    this.calories = 0,
    this.coordinates = const [],
    this.lastPosition,
  });

  RunningState copyWith({
    bool? isRunning,
    bool? isPaused,
    int? elapsedSeconds,
    double? distanceKm,
    double? currentSpeed,
    double? averagePace,
    int? calories,
    List<Map<String, dynamic>>? coordinates,
    Position? lastPosition,
  }) {
    return RunningState(
      isRunning: isRunning ?? this.isRunning,
      isPaused: isPaused ?? this.isPaused,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      distanceKm: distanceKm ?? this.distanceKm,
      currentSpeed: currentSpeed ?? this.currentSpeed,
      averagePace: averagePace ?? this.averagePace,
      calories: calories ?? this.calories,
      coordinates: coordinates ?? this.coordinates,
      lastPosition: lastPosition ?? this.lastPosition,
    );
  }
}

/// Notifier para manejar el estado de la carrera activa
class RunningNotifier extends StateNotifier<RunningState> {
  RunningNotifier() : super(RunningState());

  /// Iniciar una nueva carrera.
  ///
  /// En cinta ([conGps] a false) no se piden permisos de ubicación: no hay
  /// desplazamiento que medir y la distancia la introduce el usuario al
  /// terminar.
  Future<void> startRun({bool conGps = true}) async {
    if (conGps) {
      final hasPermission = await GPSService.requestLocationPermission();
      final isLocationEnabled = await GPSService.isLocationServiceEnabled();

      if (!hasPermission || !isLocationEnabled) {
        throw Exception('Permisos de ubicación requeridos');
      }
    }

    state = state.copyWith(
      isRunning: true,
      isPaused: false,
      elapsedSeconds: 0,
      distanceKm: 0,
      currentSpeed: 0,
      averagePace: 0,
      calories: 0,
      coordinates: [],
    );
  }

  /// Fija la distancia a mano y recalcula ritmo y calorías con ella.
  ///
  /// Se usa al terminar una sesión en cinta, donde no hay GPS.
  void setDistanciaManual(double km) {
    state = state.copyWith(distanceKm: km);
    _recalculateMetrics();
  }

  /// Pausar la carrera
  void pauseRun() {
    state = state.copyWith(isPaused: true);
  }

  /// Reanudar la carrera
  void resumeRun() {
    state = state.copyWith(isPaused: false);
  }

  /// Actualizar tiempo transcurrido (llamado cada segundo)
  void updateElapsedTime(int seconds) {
    state = state.copyWith(elapsedSeconds: seconds);
    _recalculateMetrics();
  }

  /// Agregar una nueva posición y actualizar distancia
  void updatePosition(Position position) {
    if (!state.isRunning || state.isPaused) return;

    final newCoordinate = {
      'latitude': position.latitude,
      'longitude': position.longitude,
      'altitude': position.altitude,
      'accuracy': position.accuracy,
      'timestamp': position.timestamp.toIso8601String(),
    };

    double newDistance = state.distanceKm;

    // Calcular distancia desde última posición
    if (state.lastPosition != null && state.coordinates.isNotEmpty) {
      final lastCoord = state.coordinates.last;
      final segmentDistance = GPSService.calculateDistance(
        lastCoord['latitude'],
        lastCoord['longitude'],
        position.latitude,
        position.longitude,
      );
      newDistance += segmentDistance;
    }

    final updatedCoordinates = [...state.coordinates, newCoordinate];

    state = state.copyWith(
      distanceKm: newDistance,
      lastPosition: position,
      coordinates: updatedCoordinates,
    );

    _recalculateMetrics();
  }

  /// Recalcular métricas derivadas
  void _recalculateMetrics() {
    if (state.distanceKm == 0 || state.elapsedSeconds == 0) return;

    final double averagePace = RunActivity.calculateAveragePace(
      state.distanceKm,
      state.elapsedSeconds,
    );

    final int calories = RunActivity.calculateCalories(
      state.distanceKm,
      state.elapsedSeconds,
    );

    state = state.copyWith(
      averagePace: averagePace,
      calories: calories,
    );
  }

  /// Finalizar la carrera y retornar RunActivity
  RunActivity? finishRun(String userId, String title) {
    if (!state.isRunning) return null;

    final runActivity = RunActivity(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: userId,
      title: title,
      distanceKm: state.distanceKm,
      durationSeconds: state.elapsedSeconds,
      averagePace: state.averagePace,
      calories: state.calories,
      createdAt: DateTime.now(),
      completedAt: DateTime.now(),
      coordinates: state.coordinates,
    );

    state = RunningState();
    return runActivity;
  }

  /// Cancelar la carrera actual
  void cancelRun() {
    state = RunningState();
  }
}

/// Provider para el estado de la carrera activa
final runningProvider =
    StateNotifierProvider<RunningNotifier, RunningState>((ref) {
  return RunningNotifier();
});
