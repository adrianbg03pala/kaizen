// Indice de la sesion agrupado por grupo muscular. Marca el ejercicio en
// curso, los ya completados y el progreso de series de cada uno.

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kaizen_ui.dart';
import '../../../core/models/gym_profile.dart';

class ListaPorMusculo extends StatelessWidget {
  final List<GymPlanExercise> ejercicios;
  final Map<String, GymExercise> catalogo;
  final int indice;

  /// Series totales de cada ejercicio, en el mismo orden que [ejercicios].
  final List<int> seriesPorEjercicio;

  /// Series ya completadas de cada ejercicio.
  final List<int> hechasPorEjercicio;

  final ValueChanged<int> onSeleccionar;

  const ListaPorMusculo({
    super.key,
    required this.ejercicios,
    required this.catalogo,
    required this.indice,
    required this.seriesPorEjercicio,
    required this.hechasPorEjercicio,
    required this.onSeleccionar,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final grupos = <String, List<int>>{};
    for (var i = 0; i < ejercicios.length; i++) {
      grupos.putIfAbsent(ejercicios[i].musculo, () => []).add(i);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const KSectionTitle('En esta sesión'),
        ...grupos.entries.map((g) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding:
                    const EdgeInsets.only(top: AppTheme.xs, bottom: 6, left: 2),
                child: Row(
                  children: [
                    Container(
                      width: 3,
                      height: 14,
                      decoration: BoxDecoration(
                        color: c.accent,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      Musculos.nombre(g.key).toUpperCase(),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: c.text,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1),
                    ),
                  ],
                ),
              ),
              ...g.value.map((i) {
                final ex = catalogo[ejercicios[i].exerciseId];
                final actual = i == indice;
                final hechas = hechasPorEjercicio[i];
                final completo = hechas >= seriesPorEjercicio[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: KCard(
                    highlighted: actual,
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.sm, vertical: AppTheme.sm),
                    onTap: () => onSeleccionar(i),
                    child: Row(
                      children: [
                        Icon(
                          completo
                              ? Icons.check_circle
                              : Icons.radio_button_unchecked,
                          size: 19,
                          color: completo ? c.success : c.textMuted,
                        ),
                        const SizedBox(width: AppTheme.xs),
                        Expanded(
                          child: Text(
                            ex?.name ?? ejercicios[i].exerciseId,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                        Text('$hechas/${seriesPorEjercicio[i]}',
                            style: Theme.of(context).textTheme.labelMedium),
                      ],
                    ),
                  ),
                );
              }),
            ],
          );
        }),
      ],
    );
  }
}
