import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Configuracion de conexion con el proyecto de Firebase.
///
/// Los valores de esta clase identifican el proyecto, no autorizan por si
/// mismos ninguna operacion. El control de acceso lo ejercen las reglas de
/// seguridad de Cloud Firestore, que se evaluan en el servidor. Estos mismos
/// datos viajan dentro de cualquier APK publicado y pueden extraerse de el,
/// de modo que no constituyen un secreto.
///
/// Las credenciales que si lo son, las claves de cuenta de servicio del SDK
/// de Admin, quedan fuera del control de versiones por el .gitignore.
///
/// Solo esta configurada la plataforma Android, que es el unico objetivo del
/// proyecto. Para anadir iOS o web hay que ejecutar `flutterfire configure`,
/// que regenera este fichero a partir del proyecto real.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'No hay configuracion de Firebase para web. '
        'Ejecuta "flutterfire configure" para generarla.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        throw UnsupportedError(
          'No hay configuracion de Firebase para iOS. '
          'Ejecuta "flutterfire configure" para generarla.',
        );
      default:
        throw UnsupportedError(
          'Plataforma no soportada: $defaultTargetPlatform',
        );
    }
  }

  /// Valores tomados de android/app/google-services.json, que es la fuente
  /// de verdad para la compilacion de Android: el complemento de Gradle de
  /// Google Services los lee de ahi e inicializa Firebase antes de que se
  /// ejecute main(). Esta clase existe para que la inicializacion tambien
  /// funcione si ese arranque automatico no llegase a producirse.
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyC3JAPggj5iQCKkAQFSgmM6ieZX_FXRRSM',
    appId: '1:147626890199:android:e8fc5f50360e72df0d3192',
    messagingSenderId: '147626890199',
    projectId: 'kaizen-tfg-real',
    storageBucket: 'kaizen-tfg-real.firebasestorage.app',
  );
}
