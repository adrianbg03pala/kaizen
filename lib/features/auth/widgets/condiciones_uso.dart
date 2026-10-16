import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// Condiciones de uso y tratamiento de datos.
///
/// La aplicacion almacena peso, actividad fisica e ingesta, que el Reglamento
/// General de Proteccion de Datos clasifica como datos de categoria especial.
/// Eso obliga a informar al usuario de que se recoge, para que y donde se
/// guarda, antes de que empiece a usarla.
///
/// Se muestra como hoja inferior desplegable desde la pantalla de acceso.
Future<void> mostrarCondicionesUso(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetCtx) => const _HojaCondiciones(),
  );
}

class _HojaCondiciones extends StatelessWidget {
  const _HojaCondiciones();

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final alto = MediaQuery.of(context).size.height;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: alto * 0.85),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.lg,
          0,
          AppTheme.lg,
          AppTheme.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Condiciones de uso y datos',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: AppTheme.xs),
            Text(
              'KAIZEN es una aplicación desarrollada como Trabajo Fin de '
              'Grado. No tiene finalidad comercial.',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: c.textSecondary),
            ),
            const SizedBox(height: AppTheme.lg),

            const _Bloque(
              titulo: 'Qué datos se guardan',
              texto:
                  'Al entrar con tu cuenta de Google se guardan tu nombre y '
                  'tu correo electrónico, que sirven para identificarte.\n\n'
                  'Del cuestionario inicial: edad, sexo, peso, altura, nivel '
                  'de actividad y objetivos de entrenamiento y alimentación.\n\n'
                  'De tu uso de la aplicación: los entrenamientos realizados '
                  'con sus series y pesos, las carreras con su recorrido, los '
                  'pasos diarios, los alimentos registrados y la evolución de '
                  'tu peso corporal.',
            ),

            const _Bloque(
              titulo: 'Para qué se usan',
              texto:
                  'Únicamente para hacer funcionar la aplicación: generar tu '
                  'rutina, calcular tus objetivos calóricos, ajustarlos según '
                  'tu evolución y mostrarte tu progreso.\n\n'
                  'No se usan para publicidad, no se venden y no se ceden a '
                  'terceros.',
            ),

            const _Bloque(
              titulo: 'Dónde se guardan',
              texto:
                  'En Firebase, el servicio de almacenamiento en la nube de '
                  'Google. Existen reglas de seguridad en el servidor que '
                  'impiden que ninguna otra persona acceda a tus datos: solo '
                  'tu cuenta puede leerlos y escribirlos.',
            ),

            const _Bloque(
              titulo: 'Permisos del dispositivo',
              texto:
                  'La ubicación se usa para medir tus carreras, y solo '
                  'mientras una carrera está en marcha.\n\n'
                  'El sensor de actividad se usa para contar tus pasos.\n\n'
                  'La cámara se usa para leer códigos de barras de productos. '
                  'No se guarda ninguna imagen.\n\n'
                  'Puedes denegar cualquiera de estos permisos y seguir '
                  'usando el resto de la aplicación.',
            ),

            const _Bloque(
              titulo: 'Tus datos son tuyos',
              texto:
                  'Desde tu perfil puedes borrar en cualquier momento todos '
                  'los datos que la aplicación ha guardado sobre ti.',
            ),

            const _Bloque(
              titulo: 'Sobre la información nutricional',
              texto:
                  'Los datos de los alimentos proceden de Open Food Facts, '
                  'una base de datos abierta y colaborativa. Pueden contener '
                  'errores.\n\n'
                  'Los objetivos calóricos y las rutinas que propone la '
                  'aplicación son estimaciones basadas en fórmulas de uso '
                  'común, no un consejo médico ni nutricional. Ante cualquier '
                  'duda sobre tu salud, consulta a un profesional.',
              ultimo: true,
            ),

            const SizedBox(height: AppTheme.md),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Entendido'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bloque extends StatelessWidget {
  const _Bloque({
    required this.titulo,
    required this.texto,
    this.ultimo = false,
  });

  final String titulo;
  final String texto;
  final bool ultimo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: ultimo ? 0 : AppTheme.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppTheme.space6),
          Text(texto, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}
