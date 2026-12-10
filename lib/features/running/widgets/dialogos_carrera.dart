// Dialogos de la carrera: eleccion de modo al empezar y registro manual de
// la distancia al terminar en cinta.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';

/// Donde se hace la sesion. En cinta no hay GPS, asi que la distancia la
/// introduce el usuario al terminar.
enum ModoCarrera { calle, cinta }

/// Pregunta si la sesion se hace en la calle o en cinta.
///
/// Devuelve null si el usuario cierra sin elegir.
Future<ModoCarrera?> elegirModoCarrera(BuildContext context) {
  return showModalBottomSheet<ModoCarrera>(
    context: context,
    builder: (context) {
      final c = context.c;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('¿Dónde vas a entrenar?',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                'La guía por voz funciona igual en los dos casos.',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: c.textSecondary),
              ),
              const SizedBox(height: AppTheme.lg),
              _Opcion(
                icono: Icons.terrain,
                titulo: 'En la calle',
                detalle: 'Medimos distancia y ritmo con el GPS',
                onTap: () => Navigator.pop(context, ModoCarrera.calle),
              ),
              const SizedBox(height: AppTheme.sm),
              _Opcion(
                icono: Icons.fitness_center,
                titulo: 'En cinta',
                detalle: 'Sin GPS. Nos dirás la distancia al terminar',
                onTap: () => Navigator.pop(context, ModoCarrera.cinta),
              ),
              const SizedBox(height: AppTheme.sm),
            ],
          ),
        ),
      );
    },
  );
}

class _Opcion extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String detalle;
  final VoidCallback onTap;

  const _Opcion({
    required this.icono,
    required this.titulo,
    required this.detalle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
      child: Container(
        padding: const EdgeInsets.all(AppTheme.md),
        decoration: BoxDecoration(
          border: Border.all(color: c.border),
          borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        ),
        child: Row(
          children: [
            Icon(icono, size: 26, color: c.text),
            const SizedBox(width: AppTheme.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titulo,
                      style: Theme.of(context).textTheme.titleMedium),
                  Text(detalle,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: c.textSecondary)),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: c.textMuted),
          ],
        ),
      ),
    );
  }
}

/// Pide la distancia recorrida en cinta. Devuelve los kilometros, o null si
/// el usuario prefiere guardar la sesion sin distancia.
Future<double?> pedirDistanciaCinta(
  BuildContext context, {
  required int segundos,
}) {
  final ctrl = TextEditingController();
  final minutos = segundos ~/ 60;

  // Concordancia: una sesion corta decia «Has entrenado 1 minutos», y una de
  // menos de sesenta segundos decia «0 minutos», que ademas no es cierto.
  final duracion = switch (minutos) {
    0 => 'Has entrenado menos de un minuto',
    1 => 'Has entrenado 1 minuto',
    _ => 'Has entrenado $minutos minutos',
  };

  return showDialog<double>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('¿Cuánta distancia has hecho?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$duracion. Mira la pantalla de la cinta y '
            'apunta los kilómetros para calcular tu ritmo.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppTheme.md),
          TextField(
            controller: ctrl,
            autofocus: true,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))
            ],
            decoration: const InputDecoration(
              labelText: 'Distancia',
              suffixText: 'km',
              hintText: '3,5',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Sin distancia'),
        ),
        ElevatedButton(
          onPressed: () {
            final km = double.tryParse(ctrl.text.replaceAll(',', '.'));
            Navigator.pop(context, km != null && km > 0 ? km : null);
          },
          child: const Text('Guardar'),
        ),
      ],
    ),
  );
}
