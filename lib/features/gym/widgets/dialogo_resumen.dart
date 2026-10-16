// Resumen de la sesion terminada: series, volumen, duracion y records
// batidos en cada ejercicio.

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kaizen_ui.dart';
import '../../../core/models/set_log.dart';

class DialogoResumen extends StatelessWidget {
  final String dia;
  final int series;
  final double volumen;
  final String tiempo;
  final Map<String, List<TipoRecord>> records;
  final Map<String, String> nombres;

  const DialogoResumen({
    super.key,
    required this.dia,
    required this.series,
    required this.volumen,
    required this.tiempo,
    required this.records,
    required this.nombres,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;

    return AlertDialog(
      title: Text(records.isEmpty ? 'Sesión completada' : '¡Nuevo récord!'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(dia, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: AppTheme.md),
          Row(
            children: [
              Expanded(child: KStat(value: '$series', label: 'series')),
              const SizedBox(width: 6),
              Expanded(
                  child: KStat(
                      value: '${volumen.round()}', label: 'kg totales')),
              const SizedBox(width: 6),
              Expanded(child: KStat(value: tiempo, label: 'tiempo')),
            ],
          ),
          if (records.isNotEmpty) ...[
            const SizedBox(height: AppTheme.md),
            Text('Marcas batidas',
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: AppTheme.xs),
            ...records.entries.map((e) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.emoji_events, size: 17, color: c.accent),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(nombres[e.key] ?? e.key,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall),
                            Text(
                              e.value.map((t) => t.etiqueta).join(' · '),
                              style:
                                  Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )),
          ],
        ],
      ),
      actions: [
        ElevatedButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Hecho'),
        ),
      ],
    );
  }
}
