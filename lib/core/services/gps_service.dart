import 'dart:io' show Platform;
import 'package:geolocator/geolocator.dart';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';

/// Servicio para manejar GPS y tracking de ubicación
/// Proporciona funcionalidad de ubicación en tiempo real para carreras
class GPSService {
  static const int locationUpdateDistance = 5; // 5 metros de cambio mínimo

  /// Verificar y solicitar permisos de ubicación
  static Future<bool> requestLocationPermission() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        return false;
      }

      if (permission == LocationPermission.deniedForever) {
        // El usuario ha denegado permisos permanentemente
        await Geolocator.openLocationSettings();
        return false;
      }

      return true;
    } catch (e) {
      debugPrint('Error solicitando permisos de ubicación: $e');
      return false;
    }
  }

  /// Verificar si el servicio de ubicación está habilitado
  static Future<bool> isLocationServiceEnabled() async {
    try {
      return await Geolocator.isLocationServiceEnabled();
    } catch (e) {
      debugPrint('Error verificando ubicación: $e');
      return false;
    }
  }

  /// Stream continuo de posiciones (para tracking en tiempo real)
  ///
  /// En Android se lanza como SERVICIO EN PRIMER PLANO: el GPS sigue
  /// registrando aunque el usuario apague la pantalla o cambie de app.
  /// Aparece una notificación permanente mientras dura la carrera.
  static Stream<Position> getPositionStream() {
    if (Platform.isAndroid) {
      return Geolocator.getPositionStream(
        locationSettings: AndroidSettings(
          accuracy: LocationAccuracy.best,
          distanceFilter: locationUpdateDistance,
          // Mantiene el GPS vivo con la pantalla apagada
          forceLocationManager: false,
          intervalDuration: const Duration(seconds: 2),
          foregroundNotificationConfig: const ForegroundNotificationConfig(
            notificationTitle: 'KAIZEN · Carrera en curso',
            notificationText: 'Registrando tu ruta y tiempo en segundo plano',
            notificationChannelName: 'Seguimiento de carrera',
            enableWakeLock: true,
            setOngoing: true,
          ),
        ),
      );
    }

    if (Platform.isIOS) {
      return Geolocator.getPositionStream(
        locationSettings: AppleSettings(
          accuracy: LocationAccuracy.best,
          distanceFilter: locationUpdateDistance,
          allowBackgroundLocationUpdates: true,
          pauseLocationUpdatesAutomatically: false,
          showBackgroundLocationIndicator: true,
        ),
      );
    }

    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: locationUpdateDistance,
      ),
    );
  }

  /// Distancia en kilómetros entre dos coordenadas.
  ///
  /// Fórmula del haversine, que calcula la distancia sobre la superficie de
  /// una esfera a partir de latitud y longitud. Se usa el radio medio de la
  /// Tierra: el error por no considerar el achatamiento terrestre es de unos
  /// pocos metros por kilómetro, despreciable para medir una carrera.
  static double calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const radioTierraKm = 6371.0;

    final dLat = _aRadianes(lat2 - lat1);
    final dLon = _aRadianes(lon2 - lon1);

    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_aRadianes(lat1)) *
            math.cos(_aRadianes(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);

    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return radioTierraKm * c;
  }

  static double _aRadianes(double grados) => grados * math.pi / 180.0;
}
