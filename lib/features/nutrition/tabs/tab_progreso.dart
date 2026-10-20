// Pestana de progreso: evolucion del peso, ajuste adaptativo de calorias
// y resumen de los ultimos siete dias.

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/fechas.dart';
import '../../../core/widgets/kaizen_ui.dart';
import '../../../core/models/nutrition.dart';
import '../../../core/models/user_preferences.dart';
import '../../../core/services/nutrition_service.dart';
import '../../../core/services/calorias_adaptativas.dart';
import '../widgets/grafica_peso.dart';
import '../../../core/utils/numeros.dart';

class TabProgreso extends StatelessWidget {
  final UserPreferences? prefs;
  final List<WeightLog> pesajes;
  final AjusteCalorico? ajuste;
  final Future<void> Function() onRefrescar;
  final VoidCallback onAnotarPeso;
  final void Function(AjusteCalorico) onAplicarAjuste;
  final void Function(DateTime) onVerDia;

  const TabProgreso({
    super.key,
    required this.prefs,
    required this.pesajes,
    required this.ajuste,
    required this.onRefrescar,
    required this.onAnotarPeso,
    required this.onAplicarAjuste,
    required this.onVerDia,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
  final serie = CaloriasAdaptativas.tendencia(pesajes);

  return RefreshIndicator(
    onRefresh: onRefrescar,
    color: c.text,
    backgroundColor: c.surface,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(
          AppTheme.lg, AppTheme.lg, AppTheme.lg, AppTheme.xxl),
      children: [
        // ---- Peso ----
        KCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Tu peso',
                        style: Theme.of(context).textTheme.titleLarge),
                  ),
                  ElevatedButton(
                    onPressed: onAnotarPeso,
                    style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 38),
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppTheme.md)),
                    child: const Text('Anotar'),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.sm),
              if (pesajes.isEmpty)
                Text(
                  'Apunta tu peso cada mañana en ayunas. Con tres pesajes '
                  'ya podemos calcular tu tendencia real.',
                  style: Theme.of(context).textTheme.bodyMedium,
                )
              else ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(Numeros.dec(pesajes.last.kg, 1),
                        style: Theme.of(context).textTheme.displayMedium),
                    const SizedBox(width: 4),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text('kg',
                          style:
                              Theme.of(context).textTheme.bodyMedium),
                    ),
                    const Spacer(),
                    if (serie.length >= 3)
                      _pastillaTendencia(context, 
                          CaloriasAdaptativas.cambioPorSemana(serie)),
                  ],
                ),
                const SizedBox(height: AppTheme.md),
                _graficaPeso(context, serie),
              ],
            ],
          ),
        ),

        const SizedBox(height: AppTheme.lg),

        // ---- Motor adaptativo ----
        const KSectionTitle('Tu objetivo calórico'),
        _tarjetaAjuste(context),

        const SizedBox(height: AppTheme.lg),
        const KSectionTitle('Últimos días'),
        _historialSemana(context),
      ],
    ),
  );
  }

  Widget _pastillaTendencia(BuildContext context, double cambio) {
  final c = context.c;
  final subiendo = cambio > 0.05;
  final bajando = cambio < -0.05;
  final texto = cambio.abs() < 0.05
      ? 'Estable'
      : '${cambio > 0 ? "+" : ""}${Numeros.dec(cambio, 2)} kg/sem';

  return KBadge(
    texto,
    icon: subiendo
        ? Icons.trending_up
        : bajando
            ? Icons.trending_down
            : Icons.trending_flat,
    background: c.surfaceAlt,
    foreground: c.textSecondary,
  );
  }

  Widget _graficaPeso(BuildContext context, List<({DateTime fecha, double kg})> serie) {
  if (serie.length < 2) return const SizedBox.shrink();
  return SizedBox(
    height: 130,
    child: CustomPaint(
      size: Size.infinite,
      painter: GraficaPeso(
        serie: serie,
        crudos: pesajes,
        linea: context.c.accent,
        punto: context.c.textMuted,
        rejilla: context.c.border,
        texto: context.c.textSecondary,
      ),
    ),
  );
  }

  Widget _tarjetaAjuste(BuildContext context) {
  final a = ajuste;
  final c = context.c;

  if (a == null) return const SizedBox.shrink();

  if (!a.fiable) {
    return KCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.hourglass_empty, size: 19, color: c.textSecondary),
              const SizedBox(width: 8),
              Expanded(
                child: Text('Todavía calculando',
                    style: Theme.of(context).textTheme.titleMedium),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.xs),
          Text(a.explicacion,
              style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: AppTheme.sm),
          Text(
            'Mientras tanto usamos la estimación de Mifflin-St Jeor: '
            '${a.objetivoAnterior} kcal.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  return KFeatureCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('GASTO REAL ESTIMADO',
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: c.onFeatureMuted, letterSpacing: 1)),
        const SizedBox(height: 4),
        Text('${a.gastoEstimado} kcal al día',
            style: Theme.of(context)
                .textTheme
                .displaySmall
                ?.copyWith(color: Colors.white)),
        const SizedBox(height: AppTheme.sm),
        Text(a.explicacion,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: c.onFeatureMuted)),
        if (a.haySugerencia) ...[
          const SizedBox(height: AppTheme.md),
          Row(
            children: [
              Expanded(
                child: KStat(
                    value: '${a.objetivoAnterior}',
                    label: 'ahora',
                    onDark: true),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: AppTheme.xs),
                child: Icon(Icons.arrow_forward,
                    size: 18, color: c.onFeatureMuted),
              ),
              Expanded(
                child: KStat(
                    value: '${a.objetivoNuevo}',
                    label: 'sugerido',
                    onDark: true),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.sm),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => onAplicarAjuste(a),
              child: Text(a.diferencia > 0
                  ? 'Subir a ${a.objetivoNuevo} kcal'
                  : 'Bajar a ${a.objetivoNuevo} kcal'),
            ),
          ),
        ],
      ],
    ),
  );
  }

  Widget _historialSemana(BuildContext context) {
  final objetivo = prefs?.dailyCalories ?? 2200;
  final c = context.c;

  return FutureBuilder<Map<String, List<FoodLogEntry>>>(
    future: () async {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return <String, List<FoodLogEntry>>{};
      return NutritionService.historial(user.uid, dias: 7);
    }(),
    builder: (context, snap) {
      if (!snap.hasData) {
        return const Padding(
          padding: EdgeInsets.all(AppTheme.md),
          child: Center(child: CircularProgressIndicator()),
        );
      }
      final datos = snap.data!;
      if (datos.isEmpty) {
        return KCard(
          child: Text('Aún no has registrado nada esta semana.',
              style: Theme.of(context).textTheme.bodyMedium),
        );
      }

      final dias = datos.keys.toList()..sort((a, b) => b.compareTo(a));

      return Column(
        children: dias.map((d) {
          final kcal = datos[d]!.fold<int>(0, (s, e) => s + e.kcal);
          final fecha = DateTime.parse(d);
          final cumplido = (kcal - objetivo).abs() <= objetivo * 0.1;

          return Padding(
            padding: const EdgeInsets.only(bottom: AppTheme.xs),
            child: KCard(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.md, vertical: AppTheme.sm),
              onTap: () => onVerDia(fecha),
              child: Row(
                children: [
                  Icon(
                    cumplido ? Icons.check_circle : Icons.circle_outlined,
                    size: 18,
                    color: cumplido ? c.success : c.textMuted,
                  ),
                  const SizedBox(width: AppTheme.sm),
                  Expanded(
                    child: Text(Fechas.corto(fecha),
                        style: Theme.of(context).textTheme.titleSmall),
                  ),
                  Text('$kcal kcal',
                      style: Theme.of(context).textTheme.titleSmall),
                ],
              ),
            ),
          );
        }).toList(),
      );
    },
  );
  }
}
