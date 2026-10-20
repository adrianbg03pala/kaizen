// Pestana de diario: resumen de calorias y macros del dia, agua, recetas
// recomendadas y comidas registradas por momento del dia.

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/fechas.dart';
import '../../../core/widgets/kaizen_ui.dart';
import '../../../core/models/nutrition.dart';
import '../../../core/services/recomendador_recetas.dart';
import '../../../core/utils/numeros.dart';

class TabDiario extends StatelessWidget {
  final DateTime dia;
  final List<FoodLogEntry> diario;
  final int agua;
  final Despensa despensa;
  final List<Recipe> misRecetas;
  final List<String> histRecetas;
  final ObjetivosMacros objetivos;
  final Future<void> Function() onRefrescar;
  final ValueChanged<DateTime> onCambiarDia;
  final ValueChanged<int> onSetAgua;
  final ValueChanged<FoodLogEntry> onBorrarEntrada;
  final ValueChanged<FoodLogEntry> onEditarEntrada;
  final ValueChanged<String> onAgregarAlimento;
  final VoidCallback onCopiarDeAyer;
  final ValueChanged<Recipe> onVerReceta;
  final VoidCallback onIrARecetas;

  const TabDiario({
    super.key,
    required this.dia,
    required this.diario,
    required this.agua,
    required this.despensa,
    required this.misRecetas,
    required this.histRecetas,
    required this.objetivos,
    required this.onRefrescar,
    required this.onCambiarDia,
    required this.onSetAgua,
    required this.onBorrarEntrada,
    required this.onEditarEntrada,
    required this.onAgregarAlimento,
    required this.onCopiarDeAyer,
    required this.onVerReceta,
    required this.onIrARecetas,
  });

  int get _kcal => diario.fold<int>(0, (s, e) => s + e.kcal);
  double get _prot => diario.fold<double>(0, (s, e) => s + e.proteina);
  double get _carb => diario.fold<double>(0, (s, e) => s + e.carbos);
  double get _grasa => diario.fold<double>(0, (s, e) => s + e.grasa);
  bool get _esHoy => DateUtils.isSameDay(dia, DateTime.now());

  @override
  Widget build(BuildContext context) {
    final obj = objetivos;
    final restantes = obj.kcal - _kcal;
    final progreso =
        obj.kcal == 0 ? 0.0 : (_kcal / obj.kcal).clamp(0.0, 1.0);
    final c = context.c;

    return RefreshIndicator(
      onRefresh: onRefrescar,
      color: c.text,
      backgroundColor: c.surface,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
            AppTheme.lg, AppTheme.md, AppTheme.lg, AppTheme.xxl),
        children: [
          _selectorDia(context),
          const SizedBox(height: AppTheme.md),

          // ---- Resumen del día ----
          KFeatureCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('CALORÍAS',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: c.onFeatureMuted, letterSpacing: 1)),
                const SizedBox(height: AppTheme.xs),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text('$_kcal',
                        style: Theme.of(context)
                            .textTheme
                            .displayLarge
                            ?.copyWith(color: Colors.white, fontSize: 44)),
                    const SizedBox(width: 6),
                    Text('/ ${obj.kcal} kcal',
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: c.onFeatureMuted)),
                  ],
                ),
                const SizedBox(height: AppTheme.sm),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                  child: LinearProgressIndicator(
                    value: progreso,
                    minHeight: 8,
                    backgroundColor: Colors.white.withValues(alpha: 0.15),
                    valueColor: AlwaysStoppedAnimation(
                        restantes < -100 ? c.error : c.accent),
                  ),
                ),
                const SizedBox(height: AppTheme.xs),
                Text(
                  restantes >= 0
                      ? 'Te quedan $restantes kcal'
                      : 'Te has pasado ${-restantes} kcal',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: c.onFeatureMuted),
                ),
                const SizedBox(height: AppTheme.md),

                // ---- Macros con objetivo ----
                _barraMacro(context, 'Proteína', _prot, obj.proteinaG.toDouble()),
                const SizedBox(height: AppTheme.xs),
                _barraMacro(context, 'Hidratos', _carb, obj.carbosG.toDouble()),
                const SizedBox(height: AppTheme.xs),
                _barraMacro(context, 'Grasas', _grasa, obj.grasaG.toDouble()),
              ],
            ),
          ),

          const SizedBox(height: AppTheme.md),
          _bloqueAgua(context),

          if (_esHoy) ...[
            const SizedBox(height: AppTheme.lg),
            _bloqueRecomendaciones(context, obj),
          ],

          const SizedBox(height: AppTheme.lg),
          ...['desayuno', 'comida', 'cena', 'snack']
              .map((m) => _bloqueMomento(context, m)),

          const SizedBox(height: AppTheme.sm),
          OutlinedButton.icon(
            onPressed: onCopiarDeAyer,
            icon: const Icon(Icons.content_copy, size: 18),
            label: const Text('Copiar todo lo de ayer'),
          ),
        ],
      ),
    );
  }
  Widget _selectorDia(BuildContext context) {
    final c = context.c;
    return Row(
      children: [
        IconButton(
          onPressed: () {
            onCambiarDia(dia.subtract(const Duration(days: 1)));
            onRefrescar();
          },
          icon: const Icon(Icons.chevron_left),
        ),
        Expanded(
          child: Text(
            _esHoy ? 'Hoy' : Fechas.largo(dia),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        IconButton(
          onPressed: _esHoy
              ? null
              : () {
                  onCambiarDia(dia.add(const Duration(days: 1)));
                  onRefrescar();
                },
          icon: Icon(Icons.chevron_right,
              color: _esHoy ? c.textMuted : c.text),
        ),
      ],
    );
  }
  Widget _barraMacro(BuildContext context, String nombre, double actual, double objetivo) {
    final c = context.c;
    final ratio = objetivo <= 0 ? 0.0 : (actual / objetivo).clamp(0.0, 1.0);
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(nombre,
                  style: Theme.of(context)
                      .textTheme
                      .labelMedium
                      ?.copyWith(color: c.onFeatureMuted)),
            ),
            Text('${actual.round()} / ${objetivo.round()} g',
                style: Theme.of(context)
                    .textTheme
                    .labelMedium
                    ?.copyWith(color: Colors.white)),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppTheme.radiusFull),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 5,
            backgroundColor: Colors.white.withValues(alpha: 0.15),
            valueColor: AlwaysStoppedAnimation(c.accent),
          ),
        ),
      ],
    );
  }
  Widget _bloqueAgua(BuildContext context) {
    final c = context.c;
    const objetivo = 8;
    return KCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.water_drop_outlined, size: 19, color: c.text),
              const SizedBox(width: 6),
              Expanded(
                child: Text('Agua',
                    style: Theme.of(context).textTheme.titleMedium),
              ),
              Text(
                '${Numeros.dec(agua * WaterLog.mlPorVaso / 1000, 2)} L',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
          const SizedBox(height: AppTheme.sm),
          Row(
            children: [
              Expanded(
                child: Row(
                  children: List.generate(objetivo, (i) {
                    final lleno = i < agua;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => onSetAgua(i + 1 == agua ? i : i + 1),
                        child: Container(
                          height: 34,
                          margin: EdgeInsets.only(
                              right: i == objetivo - 1 ? 0 : 4),
                          decoration: BoxDecoration(
                            color: lleno ? c.accent : c.surfaceAlt,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                                color: lleno ? c.accent : c.border),
                          ),
                          child: Icon(
                            Icons.water_drop,
                            size: 15,
                            color: lleno ? c.onAccent : c.textMuted,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(width: AppTheme.xs),
              GestureDetector(
                onTap: () => onSetAgua(agua + 1),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: c.surfaceAlt,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: c.border),
                  ),
                  child: Icon(Icons.add, size: 17, color: c.text),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            agua >= objetivo
                ? 'Objetivo cumplido'
                : '${objetivo - agua} vasos para llegar a los 2 litros',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  /// Recetas sugeridas según lo que le queda por comer hoy
  Widget _bloqueRecomendaciones(BuildContext context, ObjetivosMacros obj) {
    final momento = RecomendadorRecetas.momentoAhora();
    final sugerencias = RecomendadorRecetas.recomendar(
      momento: momento,
      kcalRestantes: obj.kcal - _kcal,
      proteinaRestante: obj.proteinaG - _prot,
      historial: histRecetas,
      despensa: despensa,
      propias: misRecetas,
      cuantas: 3,
    );

    if (sugerencias.isEmpty) return const SizedBox.shrink();
    final c = context.c;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KSectionTitle(
          'Te recomendamos para $momento',
          actionLabel: 'Ver todas',
          onAction: onIrARecetas,
        ),
        SizedBox(
          height: 138,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: sugerencias.length,
            itemBuilder: (_, i) {
              final s = sugerencias[i];
              return Container(
                width: 210,
                margin: EdgeInsets.only(
                    right: i == sugerencias.length - 1 ? 0 : AppTheme.xs),
                child: KCard(
                  padding: const EdgeInsets.all(AppTheme.sm),
                  onTap: () => onVerReceta(s.receta),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.receta.nombre,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        s.motivoPrincipal,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: c.onAccentSoft),
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          KBadge('${s.kcal} kcal'),
                          const SizedBox(width: 5),
                          KBadge('${s.proteina.round()} g prot',
                              background: c.surfaceAlt,
                              foreground: c.textSecondary),
                          const Spacer(),
                          Text('${s.receta.minutos} min',
                              style:
                                  Theme.of(context).textTheme.labelMedium),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
  Widget _bloqueMomento(BuildContext context, String momento) {
    final items = diario.where((e) => e.momento == momento).toList();
    final kcal = items.fold<int>(0, (s, e) => s + e.kcal);
    final titulo = momento[0].toUpperCase() + momento.substring(1);
    final c = context.c;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.sm),
      child: KCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(titulo,
                      style: Theme.of(context).textTheme.titleLarge),
                ),
                if (kcal > 0)
                  Text('$kcal kcal',
                      style: Theme.of(context).textTheme.labelMedium),
                const SizedBox(width: AppTheme.xs),
                GestureDetector(
                  onTap: () => onAgregarAlimento(momento),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                        color: c.accent, shape: BoxShape.circle),
                    child: Icon(Icons.add, size: 19, color: c.onAccent),
                  ),
                ),
              ],
            ),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('Nada registrado',
                    style: Theme.of(context).textTheme.bodySmall),
              )
            else
              ...items.map((e) => InkWell(
                    onTap: () => onEditarEntrada(e),
                    borderRadius:
                        BorderRadius.circular(AppTheme.radiusSmall),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(e.nombre,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall),
                                Text('${e.gramos} g · ${e.kcal} kcal',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall),
                              ],
                            ),
                          ),
                          Icon(Icons.edit_outlined,
                              size: 15, color: c.textMuted),
                          const SizedBox(width: AppTheme.sm),
                          GestureDetector(
                            onTap: () => onBorrarEntrada(e),
                            child: Icon(Icons.close,
                                size: 17, color: c.textMuted),
                          ),
                        ],
                      ),
                    ),
                  )),
          ],
        ),
      ),
    );
  }
}
