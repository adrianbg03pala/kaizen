// Ficha anatomica del ejercicio: figura humana con los musculos implicados
// y las etiquetas de principales y secundarios.

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kaizen_ui.dart';
import '../../../core/widgets/muneco_muscular.dart';
import '../../../core/models/gym_profile.dart';

class AnatomiaEjercicio extends StatelessWidget {
  final GymExercise ejercicio;

  const AnatomiaEjercicio({super.key, required this.ejercicio});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return KCard(
      child: Row(
        children: [
          MunecoMuscular(
            principales: ejercicio.musculos,
            secundarios: ejercicio.musculosSecundarios,
            alto: 140,
          ),
          const SizedBox(width: AppTheme.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Músculos que trabaja',
                    style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: AppTheme.xs),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ...ejercicio.musculos.map((m) => KBadge(Musculos.nombre(m))),
                    ...ejercicio.musculosSecundarios.map((m) => KBadge(
                          Musculos.nombre(m),
                          background: c.surfaceAlt,
                          foreground: c.textSecondary,
                        )),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
