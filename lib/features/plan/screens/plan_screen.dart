import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kaizen_ui.dart';
import '../../../core/models/gym_profile.dart';
import '../../../core/models/user_preferences.dart';
import '../../../core/data/running_plans.dart';
import '../../../core/models/running_phase.dart';
import '../../running/widgets/desglose_sesion.dart';
import '../../../core/providers/user_preferences_provider.dart';
import '../../../core/services/gym_service.dart';
import '../../../core/services/completed_sessions_service.dart';
import '../../gym/screens/gym_workout_screen.dart';
import '../../running/screens/active_run_screen.dart';

/// Pestaña 2: el plan completo. Muestra gimnasio o running según el usuario.
class PlanScreen extends ConsumerStatefulWidget {
  const PlanScreen({super.key});

  @override
  ConsumerState<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends ConsumerState<PlanScreen> {
  bool _loading = true;

  GymPlan? _plan;
  Map<String, GymExercise> _ejercicios = {};

  RunningPlan? _planRun;
  Set<String> _sesionesHechas = {};
  int _semanaAbierta = 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _cargar());
  }

  Future<void> _cargar() async {
    final user = FirebaseAuth.instance.currentUser;
    final prefs = ref.read(userPreferencesProvider);
    if (user == null || prefs == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    try {
      if (prefs.isGym) {
        final planes = await GymService.getUserPlans(user.uid);
        final ejercicios = await GymService.getAllExercises();
        if (!mounted) return;
        setState(() {
          _plan = planes.isEmpty ? null : planes.first;
          _ejercicios = {for (final e in ejercicios) e.id: e};
          _loading = false;
        });
      } else {
        final plan = _buscarPlanRun(prefs);
        final hechas =
            await CompletedSessionsService.getUserCompletedSessions(user.uid);
        if (!mounted) return;

        var semana = 1;
        if (plan != null) {
          for (final w in plan.semanas) {
            final todas = w.sessions.every((s) => hechas
                .any((c) => c.weekNumber == w.weekNumber && c.sessionNumber == s.dia));
            if (!todas) {
              semana = w.weekNumber;
              break;
            }
          }
        }

        setState(() {
          _planRun = plan;
          _sesionesHechas =
              hechas.map((c) => '${c.weekNumber}-${c.sessionNumber}').toSet();
          _semanaAbierta = semana;
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('Error cargando plan: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  RunningPlan? _buscarPlanRun(UserPreferences prefs) {
    final dist = prefs.distance ?? '5k';
    final dias = prefs.daysPerWeekRunning ?? 3;
    try {
      return RunningPlansData.plans.firstWhere((p) =>
          p.id.toLowerCase().startsWith(dist.toLowerCase()) &&
          p.diasPorSemana == dias);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(userPreferencesProvider);

    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(prefs?.isRunning ?? false ? 'Tu plan' : 'Tu rutina'),
      ),
      body: RefreshIndicator(
        onRefresh: _cargar,
        color: context.c.text,
        backgroundColor: context.c.surface,
        child: (prefs?.isRunning ?? false) ? _vistaRunning() : _vistaGym(),
      ),
    );
  }

  // ==========================================================
  //  GIMNASIO
  // ==========================================================
  Widget _vistaGym() {
    if (_plan == null || _plan!.days.isEmpty) {
      return ListView(
        children: [
          const SizedBox(height: AppTheme.xxl),
          KEmptyState(
            icon: Icons.fitness_center,
            title: 'Sin rutina',
            message: 'Contesta unas preguntas y te creamos una a medida.',
            actionLabel: 'Crear rutina',
            onAction: () => context.go('/onboarding'),
          ),
        ],
      );
    }

    final hechos = _plan!.days.where((d) => d.completed).length;
    final pendientes = _plan!.days.where((d) => !d.completed).toList();
    final siguiente = pendientes.isEmpty ? null : pendientes.first;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
          AppTheme.lg, 0, AppTheme.lg, AppTheme.xxl),
      children: [
        KCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Ciclo actual',
                      style: Theme.of(context).textTheme.titleMedium),
                  Text('$hechos de ${_plan!.days.length}',
                      style: Theme.of(context).textTheme.labelMedium),
                ],
              ),
              const SizedBox(height: AppTheme.sm),
              KSegmentedProgress(
                total: _plan!.days.length,
                completed: hechos,
                height: 8,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTheme.lg),
        ..._plan!.days.map((d) => Padding(
              padding: const EdgeInsets.only(bottom: AppTheme.sm),
              child: _tarjetaDia(d, esSiguiente: d == siguiente),
            )),
        const SizedBox(height: AppTheme.md),
        OutlinedButton.icon(
          onPressed: _rehacerRutina,
          icon: const Icon(Icons.autorenew, size: 19),
          label: const Text('Generar rutina nueva'),
        ),
      ],
    );
  }

  Widget _tarjetaDia(GymDay dia, {required bool esSiguiente}) {
    final c = context.c;

    // Agrupamos por músculo conservando el orden de la sesión
    final grupos = <String, List<GymPlanExercise>>{};
    for (final e in dia.exercises) {
      grupos.putIfAbsent(e.musculo, () => []).add(e);
    }

    final seriesTotales =
        dia.exercises.fold<int>(0, (s, e) => s + e.series);
    final resumenMusculos =
        grupos.keys.map(Musculos.nombre).join(' · ');

    return KCard(
      highlighted: esSiguiente,
      padding: const EdgeInsets.all(AppTheme.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(dia.name,
                    style: Theme.of(context).textTheme.titleLarge),
              ),
              if (dia.completed)
                Icon(Icons.check_circle, size: 21, color: c.success)
              else if (esSiguiente)
                const KBadge('Siguiente'),
            ],
          ),
          Text(
            '${dia.exercises.length} ejercicios · $seriesTotales series\n'
            '$resumenMusculos',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppTheme.sm),

          // ---- Bloques por grupo muscular ----
          ...grupos.entries.map((g) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 5),
                  child: Row(
                    children: [
                      Container(
                        width: 3,
                        height: 13,
                        decoration: BoxDecoration(
                          color: c.accent,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        Musculos.nombre(g.key).toUpperCase(),
                        style: Theme.of(context)
                            .textTheme
                            .labelSmall
                            ?.copyWith(
                                color: c.text,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1),
                      ),
                    ],
                  ),
                ),
                ...g.value.map((e) {
                  final ex = _ejercicios[e.exerciseId];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 5, left: 10),
                    child: Row(
                      children: [
                        if (ex?.esCompuesto ?? false)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              color: c.accentSoft,
                              borderRadius: BorderRadius.circular(3),
                            ),
                            // Antes ponia solo "C". Nadie entendia que
                            // significaba, ni siquiera su autor pasado un
                            // tiempo, asi que va la palabra completa.
                            child: Text('Compuesto',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                        color: c.onAccentSoft,
                                        fontWeight: FontWeight.w600)),
                          )
                        else
                          Container(
                            width: 5,
                            height: 5,
                            margin: const EdgeInsets.symmetric(horizontal: 5),
                            decoration: BoxDecoration(
                                color: c.textMuted, shape: BoxShape.circle),
                          ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            ex?.name ?? e.exerciseId,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                        Text('${e.series}×${e.reps}',
                            style: Theme.of(context).textTheme.labelMedium),
                      ],
                    ),
                  );
                }),
              ],
            );
          }),

          if (dia.exercises.isEmpty)
            Text('Sin ejercicios disponibles con tu material',
                style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: AppTheme.sm),
          SizedBox(
            width: double.infinity,
            child: dia.completed
                ? OutlinedButton(
                    onPressed: () => _abrirGym(dia),
                    child: const Text('Repetir sesión'),
                  )
                : ElevatedButton(
                    onPressed: () => _abrirGym(dia),
                    child: const Text('Empezar'),
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _abrirGym(GymDay dia) async {
    await Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (_) => GymWorkoutScreen(
          plan: _plan!,
          day: dia,
          exercisesMap: _ejercicios,
        ),
        fullscreenDialog: true,
      ),
    );
    _cargar();
  }

  Future<void> _rehacerRutina() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('¿Generar rutina nueva?'),
        content: const Text(
            'Se crean ejercicios distintos con la misma configuración. '
            'Tu histórico se mantiene.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogCtx, false),
              child: const Text('Cancelar')),
          TextButton(
              onPressed: () => Navigator.pop(dialogCtx, true),
              child: const Text('Generar')),
        ],
      ),
    );
    if (ok != true) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final perfil = await GymService.getGymProfile(user.uid);
    if (perfil == null) {
      if (mounted) context.go('/onboarding');
      return;
    }

    final ejercicios = await GymService.getAllExercises();
    final nuevo = GymService.generatePlan(user.uid, perfil, ejercicios);
    await GymService.savePlan(user.uid, nuevo);
    _cargar();
  }

  // ==========================================================
  //  RUNNING
  // ==========================================================
  Widget _vistaRunning() {
    if (_planRun == null) {
      return ListView(
        children: [
          const SizedBox(height: AppTheme.xxl),
          KEmptyState(
            icon: Icons.directions_run,
            title: 'Sin plan',
            message: 'Elige distancia y días para generar tu plan.',
            actionLabel: 'Configurar',
            onAction: () => context.go('/onboarding'),
          ),
        ],
      );
    }

    final total = _planRun!.semanas
        .fold<int>(0, (s, w) => s + w.sessions.length);

    return ListView(
      padding: const EdgeInsets.fromLTRB(
          AppTheme.lg, 0, AppTheme.lg, AppTheme.xxl),
      children: [
        KCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_planRun!.nombre,
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                '${_planRun!.semanas.length} semanas · '
                '${_planRun!.diasPorSemana} días · '
                '${_sesionesHechas.length} de $total hechas',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: AppTheme.sm),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                child: LinearProgressIndicator(
                  value: total == 0 ? 0 : _sesionesHechas.length / total,
                  minHeight: 8,
                  backgroundColor: context.c.border,
                  valueColor: AlwaysStoppedAnimation(context.c.accent),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTheme.lg),
        ..._planRun!.semanas.map(_tarjetaSemana),
      ],
    );
  }

  Widget _tarjetaSemana(Week semana) {
    final c = context.c;
    final abierta = semana.weekNumber == _semanaAbierta;
    final hechas = semana.sessions
        .where((s) => _sesionesHechas.contains('${semana.weekNumber}-${s.dia}'))
        .length;
    final completa = hechas == semana.sessions.length;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.sm),
      child: KCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            InkWell(
              onTap: () => setState(() =>
                  _semanaAbierta = abierta ? -1 : semana.weekNumber),
              borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.md),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Semana ${semana.weekNumber}',
                              style:
                                  Theme.of(context).textTheme.titleLarge),
                          Text('$hechas de ${semana.sessions.length} sesiones',
                              style:
                                  Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                    if (completa)
                      Icon(Icons.check_circle, size: 21, color: c.success),
                    const SizedBox(width: AppTheme.xs),
                    Icon(
                      abierta ? Icons.expand_less : Icons.expand_more,
                      color: c.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
            if (abierta)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    AppTheme.md, 0, AppTheme.md, AppTheme.md),
                child: Column(
                  children: semana.sessions
                      .map((s) => _filaSesion(semana.weekNumber, s))
                      .toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Desglose de la sesión en bloques, plegado para no alargar la lista.
  Widget _desglosePlegable(Session sesion) {
    final ins = RunningInstructionsParser.parse(sesion.instrucciones);
    if (ins.vacia) {
      return Text(sesion.instrucciones,
          style: Theme.of(context).textTheme.bodySmall);
    }

    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: AppTheme.xs),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        title: Text(
          '${ins.bloques.length} bloques · ${ins.phases.length} fases',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        children: [DesgloseSesion(instrucciones: ins)],
      ),
    );
  }

  Widget _filaSesion(int semana, Session sesion) {
    final c = context.c;
    final hecha = _sesionesHechas.contains('$semana-${sesion.dia}');

    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.xs),
      padding: const EdgeInsets.all(AppTheme.sm),
      decoration: BoxDecoration(
        color: c.surfaceAlt,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                hecha ? Icons.check_circle : Icons.radio_button_unchecked,
                size: 18,
                color: hecha ? c.success : c.textMuted,
              ),
              const SizedBox(width: AppTheme.xs),
              Expanded(
                child: Text('Sesión ${sesion.dia} · ${sesion.intensidad}',
                    style: Theme.of(context).textTheme.titleSmall),
              ),
              Text('${sesion.duracion} min',
                  style: Theme.of(context).textTheme.labelMedium),
            ],
          ),
          const SizedBox(height: 6),
          _desglosePlegable(sesion),
          const SizedBox(height: AppTheme.xs),
          SizedBox(
            width: double.infinity,
            height: 40,
            child: hecha
                ? OutlinedButton(
                    onPressed: () => _abrirRun(semana, sesion),
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 40)),
                    child: const Text('Repetir'),
                  )
                : ElevatedButton(
                    onPressed: () => _abrirRun(semana, sesion),
                    style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 40)),
                    child: const Text('Empezar'),
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _abrirRun(int semana, Session sesion) async {
    await Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (_) => ActiveRunScreen(
          session: sesion,
          weekNumber: semana,
          sessionNumber: sesion.dia,
          planId: _planRun!.id,
        ),
        fullscreenDialog: true,
      ),
    );
    _cargar();
  }
}
