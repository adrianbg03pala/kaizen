// Desglose de una sesion de carrera en bloques: calentamiento, trabajo
// principal (con sus repeticiones) y enfriamiento.
//
// Se usa en tres sitios: en la vista previa antes de empezar, durante la
// carrera resaltando la fase en curso, y en el detalle de la semana del plan.

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/models/running_phase.dart';

class DesgloseSesion extends StatelessWidget {
  final RunningInstructions instrucciones;

  /// Indice de la fase en curso dentro de la secuencia plana. Si es null,
  /// no se resalta nada (vista previa).
  final int? faseActual;

  const DesgloseSesion({
    super.key,
    required this.instrucciones,
    this.faseActual,
  });

  @override
  Widget build(BuildContext context) {
    if (instrucciones.bloques.isEmpty) {
      return Text(
        instrucciones.rawInstructions,
        style: Theme.of(context).textTheme.bodyMedium,
      );
    }

    // Indice de la primera fase de cada bloque en la secuencia plana, para
    // saber que bloque contiene la fase en curso.
    var acumulado = 0;
    final inicios = <int>[];
    for (final b in instrucciones.bloques) {
      inicios.add(acumulado);
      acumulado += b.fases.length * b.repeticiones;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < instrucciones.bloques.length; i++)
          _Bloque(
            bloque: instrucciones.bloques[i],
            numero: i + 1,
            indiceInicial: inicios[i],
            faseActual: faseActual,
          ),
      ],
    );
  }
}

class _Bloque extends StatelessWidget {
  final BloqueSesion bloque;
  final int numero;
  final int indiceInicial;
  final int? faseActual;

  const _Bloque({
    required this.bloque,
    required this.numero,
    required this.indiceInicial,
    required this.faseActual,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final fin = indiceInicial + bloque.fases.length * bloque.repeticiones;
    final dentro = faseActual != null &&
        faseActual! >= indiceInicial &&
        faseActual! < fin;

    // Vuelta actual dentro de un bloque repetido.
    final vuelta = dentro && bloque.repeticiones > 1
        ? (faseActual! - indiceInicial) ~/ bloque.fases.length + 1
        : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ---- Cabecera del bloque ----
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.sm, vertical: 7),
            decoration: BoxDecoration(
              color: dentro ? c.accent : c.surfaceAlt,
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppTheme.radiusSmall)),
            ),
            child: Row(
              children: [
                if (bloque.repeticiones > 1) ...[
                  Icon(Icons.repeat,
                      size: 15,
                      color: dentro ? c.onAccent : c.textSecondary),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Text(
                    bloque.repeticiones > 1
                        ? 'Repetición x${bloque.repeticiones}'
                        : bloque.tipo.titulo,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: dentro ? c.onAccent : c.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
                if (vuelta != null)
                  Text('$vuelta / ${bloque.repeticiones}',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: dentro ? c.onAccent : c.textSecondary)),
              ],
            ),
          ),

          // ---- Fases ----
          Container(
            decoration: BoxDecoration(
              color: c.surface,
              border: Border.all(color: c.border),
              borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(AppTheme.radiusSmall)),
            ),
            child: Column(
              children: [
                for (var f = 0; f < bloque.fases.length; f++)
                  _Fase(
                    fase: bloque.fases[f],
                    numero: numero,
                    primera: f == 0,
                    activa: dentro &&
                        (faseActual! - indiceInicial) % bloque.fases.length ==
                            f,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Fase extends StatelessWidget {
  final RunningPhase fase;
  final int numero;
  final bool primera;
  final bool activa;

  const _Fase({
    required this.fase,
    required this.numero,
    required this.primera,
    required this.activa,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final corriendo = fase.tipo == TipoActividad.correr;

    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.sm, vertical: AppTheme.sm),
      decoration: BoxDecoration(
        color: activa ? c.accentSoft : Colors.transparent,
        border: primera
            ? null
            : Border(top: BorderSide(color: c.border, width: 0.5)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            child: primera
                ? Text('$numero',
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(color: c.textMuted))
                : null,
          ),
          Expanded(
            child: Text(
              '${fase.formattedTime} ${corriendo ? "corriendo" : "andando"}',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: activa ? FontWeight.w700 : FontWeight.w500,
                  ),
            ),
          ),
          Icon(
            corriendo ? Icons.directions_run : Icons.directions_walk,
            size: 17,
            color: corriendo ? c.text : c.textSecondary,
          ),
          const SizedBox(width: 5),
          Text(
            fase.tipo.etiqueta,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: corriendo ? c.text : c.textSecondary,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
          ),
        ],
      ),
    );
  }
}
