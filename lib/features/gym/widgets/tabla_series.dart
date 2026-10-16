// Tabla de series del ejercicio en curso: numero de serie, lo que se hizo la
// vez anterior, los campos de peso y repeticiones y la marca de completada.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kaizen_ui.dart';
import '../../../core/models/set_log.dart';
import 'serie_en_curso.dart';

class TablaSeries extends StatelessWidget {
  final List<SerieEnCurso> series;

  /// Series de la ultima vez que se hizo este ejercicio.
  final List<SetLog> previas;

  /// Repeticiones que marca el plan, usadas como texto de ayuda.
  final int repsObjetivo;

  final ValueChanged<int> onMarcar;
  final VoidCallback onAnadir;
  final VoidCallback onQuitar;

  const TablaSeries({
    super.key,
    required this.series,
    required this.previas,
    required this.repsObjetivo,
    required this.onMarcar,
    required this.onAnadir,
    required this.onQuitar,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    
    

    return KCard(
      padding: const EdgeInsets.fromLTRB(
          AppTheme.sm, AppTheme.sm, AppTheme.sm, AppTheme.sm),
      child: Column(
        children: [
          // ---- Encabezado ----
          Padding(
            padding: const EdgeInsets.only(bottom: 6, left: 4, right: 4),
            child: Row(
              children: [
                SizedBox(
                  width: 34,
                  child: Text('SERIE',
                      style: Theme.of(context).textTheme.labelSmall),
                ),
                Expanded(
                  child: Text('ANTERIOR',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelSmall),
                ),
                SizedBox(
                  width: 62,
                  child: Text('KG',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelSmall),
                ),
                SizedBox(
                  width: 58,
                  child: Text('REPS',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelSmall),
                ),
                const SizedBox(width: 42),
              ],
            ),
          ),
          Divider(color: c.border, height: 1),

          // ---- Filas ----
          ...List.generate(series.length, (i) {
            final s = series[i];
            final ref = i < previas.length ? previas[i] : null;

            return Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
              decoration: BoxDecoration(
                color: s.hecha ? c.accentSoft : Colors.transparent,
                borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 34,
                    child: Text('${i + 1}',
                        style: Theme.of(context).textTheme.titleMedium),
                  ),
                  Expanded(
                    child: Text(
                      ref?.resumen ?? '—',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  _campo(context, s.peso, s.hecha, repsObjetivo.toString(), ancho: 62),
                  const SizedBox(width: 4),
                  _campo(context, s.reps, s.hecha, repsObjetivo.toString(),
                      ancho: 54, soloEnteros: true),
                  const SizedBox(width: 4),
                  GestureDetector(
                    onTap: () => onMarcar(i),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: s.hecha ? c.accent : c.surfaceAlt,
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusSmall),
                        border: Border.all(
                            color: s.hecha ? c.accent : c.border),
                      ),
                      child: Icon(Icons.check,
                          size: 19,
                          color: s.hecha ? c.onAccent : c.textMuted),
                    ),
                  ),
                ],
              ),
            );
          }),

          const SizedBox(height: AppTheme.xs),
          Divider(color: c.border, height: 1),
          const SizedBox(height: 6),

          // ---- Añadir / quitar serie ----
          Row(
            children: [
              Expanded(
                child: TextButton.icon(
                  onPressed: onAnadir,
                  icon: const Icon(Icons.add, size: 17),
                  label: const Text('Añadir serie'),
                ),
              ),
              if (series.length > 1)
                TextButton(
                  onPressed: onQuitar,
                  child: Text('Quitar',
                      style: TextStyle(color: c.textSecondary)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _campo(
    BuildContext context,
    TextEditingController ctrl,
    bool bloqueado,
    String hint, {
    required double ancho,
    bool soloEnteros = false,
  }) {
    final c = context.c;
    return SizedBox(
      width: ancho,
      height: 38,
      child: TextField(
        controller: ctrl,
        enabled: !bloqueado,
        textAlign: TextAlign.center,
        keyboardType: TextInputType.numberWithOptions(decimal: !soloEnteros),
        inputFormatters: soloEnteros
            ? [FilteringTextInputFormatter.digitsOnly]
            : [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
        style: Theme.of(context).textTheme.titleMedium,
        decoration: InputDecoration(
          hintText: hint,
          isDense: true,
          filled: true,
          fillColor: bloqueado ? Colors.transparent : c.surfaceAlt,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
            borderSide: BorderSide(color: c.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
            borderSide: BorderSide(color: c.border),
          ),
          disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
            borderSide: const BorderSide(color: Colors.transparent),
          ),
        ),
      ),
    );
  }

  // ----------------------------------------------------------
}
