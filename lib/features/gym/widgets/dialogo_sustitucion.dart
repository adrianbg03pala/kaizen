// Dialogo de sustitucion de ejercicio: muestra alternativas equivalentes
// con los musculos que trabajan y el material que necesitan.

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kaizen_ui.dart';
import '../../../core/widgets/muneco_muscular.dart';
import '../../../core/models/gym_profile.dart';

class DialogoSustitucion extends StatelessWidget {
  final GymExercise actual;
  final List<GymExercise> alternativas;

  const DialogoSustitucion({
    super.key,
    required this.actual,
    required this.alternativas,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return AlertDialog(
      title: const Text('Cambiar ejercicio'),
      contentPadding:
          const EdgeInsets.fromLTRB(AppTheme.lg, AppTheme.sm, AppTheme.lg, 0),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('¿Máquina ocupada? Estas trabajan el mismo músculo:',
              style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: AppTheme.md),
          ...alternativas.map((alt) => Padding(
                padding: const EdgeInsets.only(bottom: AppTheme.xs),
                child: KCard(
                  padding: const EdgeInsets.all(AppTheme.sm),
                  onTap: () => Navigator.pop(context, alt),
                  child: Row(
                    children: [
                      MunecoMuscular(
                        principales: alt.musculos,
                        secundarios: alt.musculosSecundarios,
                        alto: 66,
                      ),
                      const SizedBox(width: AppTheme.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(alt.name,
                                style:
                                    Theme.of(context).textTheme.titleSmall),
                            const SizedBox(height: 3),
                            Text(alt.equipamientoText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style:
                                    Theme.of(context).textTheme.bodySmall),
                            const SizedBox(height: 5),
                            if (alt.patron == actual.patron)
                              const KBadge('Mismo movimiento')
                            else
                              KBadge(
                                alt.esCompuesto
                                    ? 'Compuesto'
                                    : 'Aislamiento',
                                background: c.surfaceAlt,
                                foreground: c.textSecondary,
                              ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right, color: c.textMuted),
                    ],
                  ),
                ),
              )),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Dejarlo como está'),
        ),
      ],
    );
  }
}

// ============================================================
//  RESUMEN FINAL CON RÉCORDS
// ============================================================
