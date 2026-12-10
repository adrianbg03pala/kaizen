import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/fechas.dart';
import '../../../core/widgets/kaizen_ui.dart';
import '../../../core/models/gym_profile.dart';
import '../../../core/models/running_record.dart';
import '../../../core/models/set_log.dart';
import '../../../core/services/set_log_service.dart';
import '../../../core/models/user_preferences.dart';
import '../../../core/data/running_plans.dart';
import '../../../core/models/running_phase.dart';
import '../../running/widgets/desglose_sesion.dart';
import '../widgets/tarjeta_pasos.dart';
import '../widgets/accesos_rapidos.dart';
import '../../../core/providers/user_preferences_provider.dart';
import '../../../core/services/gym_service.dart';
import '../../../core/services/running_records_service.dart';
import '../../../core/services/completed_sessions_service.dart';
import '../../gym/screens/gym_workout_screen.dart';
import '../../running/screens/active_run_screen.dart';
import '../../../core/utils/numeros.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  bool _loading = true;

  // Gym
  GymPlan? _plan;
  Map<String, GymExercise> _ejercicios = {};
  List<GymHistoryEntry> _histGym = [];
  double _volumenTotal = 0;
  List<ExerciseRecord> _records = [];

  // Running
  RunningPlan? _planRun;
  List<RunningRecord> _histRun = [];
  int _sesionesRunHechas = 0;
  int _semanaRun = 1;
  int? _sesionRunNum;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _cargar());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _cargar();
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
        // Las cinco consultas son independientes entre si, asi que se
        // lanzan a la vez y se espera a todas. En serie, la pantalla
        // tardaba la suma de las cinco; asi tarda la mas lenta.
        final fPlanes = GymService.getUserPlans(user.uid);
        final fEjercicios = GymService.getAllExercises();
        final fHist = GymService.getHistory(user.uid);
        final fVolumen = SetLogService.volumenTotal(user.uid);
        final fRecords = SetLogService.records(user.uid);

        final planes = await fPlanes;
        final ejercicios = await fEjercicios;
        final hist = await fHist;
        final volumen = await fVolumen;
        final records = await fRecords;
        if (!mounted) return;
        setState(() {
          _plan = planes.isEmpty ? null : planes.first;
          _ejercicios = {for (final e in ejercicios) e.id: e};
          _histGym = hist;
          _volumenTotal = volumen;
          _records = records;
          _loading = false;
        });
      } else {
        final plan = _planRunning(prefs);
        // Igual que en la rama de gimnasio: las dos consultas no dependen
        // una de otra, de modo que se lanzan a la vez.
        final fRegistros =
            RunningRecordsService.getUserRunningRecords(user.uid);
        final fCompletadas =
            CompletedSessionsService.getUserCompletedSessions(user.uid);

        final registros = await fRegistros;
        final completadas = await fCompletadas;
        if (!mounted) return;

        int semana = 1;
        int? sesion;
        if (plan != null) {
          outer:
          for (final w in plan.semanas) {
            for (final s in w.sessions) {
              final hecha = completadas.any((c) =>
                  c.weekNumber == w.weekNumber && c.sessionNumber == s.dia);
              if (!hecha) {
                semana = w.weekNumber;
                sesion = s.dia;
                break outer;
              }
            }
          }
        }

        setState(() {
          _planRun = plan;
          _histRun = registros;
          _sesionesRunHechas = completadas.length;
          _semanaRun = semana;
          _sesionRunNum = sesion;
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('Error cargando inicio: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  RunningPlan? _planRunning(UserPreferences prefs) {
    final dist = prefs.distance ?? '5k';
    final dias = prefs.daysPerWeekRunning ?? 3;
    try {
      return RunningPlansData.plans.firstWhere(
        (p) =>
            p.id.toLowerCase().startsWith(dist.toLowerCase()) &&
            p.diasPorSemana == dias,
      );
    } catch (_) {
      return null;
    }
  }

  // ----------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(userPreferencesProvider);
    final c = context.c;

    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _cargar,
        color: c.text,
        backgroundColor: c.surface,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            _saludo(),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppTheme.lg, AppTheme.lg, AppTheme.lg, AppTheme.xxl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const KSectionTitle('Hoy toca'),
                  if (prefs?.isGym ?? true)
                    _hoyGym()
                  else ...[
                    _hoyRunning(),
                    _desgloseHoy(),
                  ],

                  // ---- Registro rápido ----
                  // Registrar una comida estaba a tres toques. Es la acción
                  // más repetida de la aplicación, así que vive aquí.
                  if (prefs?.wantsNutrition ?? false) ...[
                    const SizedBox(height: AppTheme.lg),
                    const KSectionTitle('Registrar'),
                    AccesosRapidos(
                      onRegistrar: _registrarComida,
                      onEscanear: _escanearProducto,
                      onAgua: _irANutricion,
                    ),
                  ],

                  const SizedBox(height: AppTheme.lg),
                  const KSectionTitle('Tu progreso'),
                  const TarjetaPasos(),
                  _metricas(prefs),
                  const SizedBox(height: AppTheme.lg),
                  _estaSemana(),
                  if (prefs?.isGym ?? true) _mejoresMarcas(),
                  const SizedBox(height: AppTheme.lg),
                  KSectionTitle(
                    'Actividad reciente',
                    actionLabel: _hayHistorico ? 'Ver plan' : null,
                    onAction: _hayHistorico ? () => context.go('/plan') : null,
                  ),
                  _historico(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool get _hayHistorico => _histGym.isNotEmpty || _histRun.isNotEmpty;

  // ==========================================================
  //  ACCESOS RÁPIDOS
  // ==========================================================
  /// Abre Nutrición en el momento del día indicado, listo para registrar.
  void _registrarComida(String momento) {
    context.go('/nutrition', extra: {'accion': 'registrar', 'momento': momento});
  }

  void _escanearProducto() {
    context.go('/nutrition', extra: {'accion': 'escanear'});
  }

  void _irANutricion() => context.go('/nutrition');

  // ----------------------------------------------------------
  Widget _saludo() {
    final c = context.c;
    final user = FirebaseAuth.instance.currentUser;
    final nombre = (user?.displayName ?? user?.email ?? 'atleta').split(' ').first;
    final hoy = Fechas.largo(DateTime.now());
    final saludo = Fechas.saludo();

    return Container(
      width: double.infinity,
      color: c.surfaceAlt,
      padding: const EdgeInsets.fromLTRB(
          AppTheme.lg, AppTheme.xxl, AppTheme.lg, AppTheme.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            hoy,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: c.textSecondary, letterSpacing: 1),
          ),
          const SizedBox(height: 4),
          Text(
            '$saludo, ${nombre[0].toUpperCase()}${nombre.substring(1)}',
            style: Theme.of(context).textTheme.displaySmall,
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------------
  //  HOY · GIMNASIO
  // ----------------------------------------------------------
  Widget _hoyGym() {
    final c = context.c;

    if (_plan == null || _plan!.days.isEmpty) {
      return KCard(
        padding: const EdgeInsets.all(AppTheme.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Todavía no tienes rutina',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppTheme.xs),
            Text('Responde unas preguntas y te la creamos.',
                style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: AppTheme.md),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => context.go('/onboarding'),
                child: const Text('Crear rutina'),
              ),
            ),
          ],
        ),
      );
    }

    // Primer día sin completar; si están todos, reiniciamos ciclo
    final pendiente = _plan!.days.where((d) => !d.completed).toList();
    final ciclado = pendiente.isEmpty;
    final dia = ciclado ? _plan!.days.first : pendiente.first;
    final numero = _plan!.days.indexOf(dia) + 1;

    return KFeatureCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              KBadge('Día $numero'),
              const SizedBox(width: AppTheme.xs),
              Text(
                ciclado ? 'Nueva vuelta' : '${dia.exercises.length} ejercicios',
                style: Theme.of(context)
                    .textTheme
                    .labelMedium
                    ?.copyWith(color: c.onFeatureMuted),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.sm),
          Text(
            dia.name.replaceFirst(RegExp(r'^D[íi]a \d+ · '), ''),
            style: Theme.of(context)
                .textTheme
                .headlineLarge
                ?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 4),
          Text(
            _resumenEjercicios(dia),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: c.onFeatureMuted),
          ),
          const SizedBox(height: AppTheme.md),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _abrirEntrenoGym(dia, ciclado),
              icon: const Icon(Icons.play_arrow_rounded, size: 22),
              label: const Text('Empezar sesión'),
            ),
          ),
        ],
      ),
    );
  }

  String _resumenEjercicios(GymDay dia) {
    final nombres = dia.exercises
        .map((e) => _ejercicios[e.exerciseId]?.name)
        .whereType<String>()
        .toList();
    return nombres.isEmpty ? 'Sin ejercicios' : nombres.join(' · ');
  }

  Future<void> _abrirEntrenoGym(GymDay dia, bool reiniciar) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _plan == null) return;

    if (reiniciar) {
      await GymService.resetPlanCycle(user.uid, _plan!);
    }

    if (!mounted) return;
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

  // ----------------------------------------------------------
  //  HOY · RUNNING
  // ----------------------------------------------------------
  Widget _hoyRunning() {
    final c = context.c;

    if (_planRun == null) {
      return KCard(
        padding: const EdgeInsets.all(AppTheme.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('No encontramos tu plan',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppTheme.xs),
            Text('Vuelve a configurar distancia y días.',
                style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: AppTheme.md),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => context.go('/onboarding'),
                child: const Text('Configurar plan'),
              ),
            ),
          ],
        ),
      );
    }

    if (_sesionRunNum == null) {
      return KFeatureCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const KBadge('Completado'),
            const SizedBox(height: AppTheme.sm),
            Text('Has terminado el plan',
                style: Theme.of(context)
                    .textTheme
                    .headlineLarge
                    ?.copyWith(color: Colors.white)),
            const SizedBox(height: 4),
            Text('${_planRun!.nombre} · ${_histRun.length} carreras',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: c.onFeatureMuted)),
          ],
        ),
      );
    }

    final semana = _planRun!.semanas
        .firstWhere((w) => w.weekNumber == _semanaRun);
    final sesion = semana.sessions.firstWhere((s) => s.dia == _sesionRunNum);

    return KFeatureCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              KBadge('Semana $_semanaRun'),
              const SizedBox(width: AppTheme.xs),
              Text(
                'Sesión ${sesion.dia} · ${sesion.duracion} min',
                style: Theme.of(context)
                    .textTheme
                    .labelMedium
                    ?.copyWith(color: c.onFeatureMuted),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.sm),
          Text(
            sesion.intensidad,
            style: Theme.of(context)
                .textTheme
                .headlineLarge
                ?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: AppTheme.md),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () async {
                await Navigator.of(context, rootNavigator: true).push(
                  MaterialPageRoute(
                    builder: (_) => ActiveRunScreen(
                      session: sesion,
                      weekNumber: _semanaRun,
                      sessionNumber: sesion.dia,
                      planId: _planRun!.id,
                    ),
                    fullscreenDialog: true,
                  ),
                );
                _cargar();
              },
              icon: const Icon(Icons.play_arrow_rounded, size: 22),
              label: const Text('Empezar carrera'),
            ),
          ),
        ],
      ),
    );
  }

  /// Desglose plegable de la sesión de hoy, debajo de la tarjeta.
  Widget _desgloseHoy() {
    if (_planRun == null || _sesionRunNum == null) {
      return const SizedBox.shrink();
    }
    final semana =
        _planRun!.semanas.firstWhere((w) => w.weekNumber == _semanaRun);
    final sesion = semana.sessions.firstWhere((s) => s.dia == _sesionRunNum);
    final ins = RunningInstructionsParser.parse(sesion.instrucciones);
    if (ins.vacia) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: AppTheme.sm),
      child: KCard(
        padding: EdgeInsets.zero,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            initiallyExpanded: true,
            tilePadding: const EdgeInsets.symmetric(
                horizontal: AppTheme.md, vertical: 0),
            childrenPadding: const EdgeInsets.fromLTRB(
                AppTheme.md, 0, AppTheme.md, AppTheme.md),
            title: Text('Ver la sesión paso a paso',
                style: Theme.of(context).textTheme.titleSmall),
            // Bloques y fases no son lo mismo: un bloque que se repite seis
            // veces aporta una sola entrada y doce fases. Aqui se contaban
            // las fases y se las llamaba bloques, de modo que la misma sesion
            // aparecia como «14 bloques» en inicio y como «3 bloques · 14
            // fases» en la pantalla del plan. Se unifica con esta ultima.
            subtitle: Text('${ins.minutosTotales} min · '
                '${ins.bloques.length} bloques · ${ins.phases.length} fases',
                style: Theme.of(context).textTheme.bodySmall),
            children: [DesgloseSesion(instrucciones: ins)],
          ),
        ),
      ),
    );
  }

  // ----------------------------------------------------------
  Widget _metricas(UserPreferences? prefs) {
    if (prefs?.isRunning ?? false) {
      final km = _histRun.fold<double>(0, (s, r) => s + r.distanceKm);
      final min = _histRun.fold<int>(0, (s, r) => s + r.totalSeconds) ~/ 60;
      return Row(
        children: [
          Expanded(child: KStat(value: '$_semanaRun', label: 'semana')),
          const SizedBox(width: AppTheme.xs),
          Expanded(
              child: KStat(value: '$_sesionesRunHechas', label: 'sesiones')),
          const SizedBox(width: AppTheme.xs),
          Expanded(
              child: KStat(value: Numeros.dec(km, 1), label: 'km')),
          const SizedBox(width: AppTheme.xs),
          Expanded(child: KStat(value: '$min', label: 'minutos')),
        ],
      );
    }

    final sesiones = _histGym.length;
    final min = _histGym.fold<int>(0, (s, h) => s + h.seconds) ~/ 60;

    // El volumen se expresa en toneladas en cuanto pasa del millar, porque
    // un histórico de meses llega a cifras de cinco dígitos que no se leen
    // de un vistazo. La etiqueta es «volumen» y no «kg movidos» por dos
    // motivos: entraba en dos líneas y descuadraba la fila respecto a las
    // otras tres, y habría contradicho a la propia cifra en cuanto esta
    // pasa a toneladas.
    final volumen = _volumenTotal >= 1000
        ? '${Numeros.dec(_volumenTotal / 1000, 1)} t'
        : '${_volumenTotal.round()} kg';

    // Por encima de las dos horas el minutero deja de decir nada.
    final tiempo = min >= 120 ? '${min ~/ 60} h' : '$min min';

    return Row(
      children: [
        Expanded(child: KStat(value: '$sesiones', label: 'sesiones')),
        const SizedBox(width: AppTheme.xs),
        Expanded(child: KStat(value: volumen, label: 'volumen')),
        const SizedBox(width: AppTheme.xs),
        Expanded(child: KStat(value: tiempo, label: 'tiempo')),
        const SizedBox(width: AppTheme.xs),
        Expanded(child: KStat(value: '${_racha()}', label: 'racha')),
      ],
    );
  }

  /// Mejores marcas, ordenadas por 1RM estimado
  Widget _mejoresMarcas() {
    if (_records.isEmpty) return const SizedBox.shrink();

    final conMarca = _records.where((r) => r.max1RM > 0).toList()
      ..sort((a, b) => b.max1RM.compareTo(a.max1RM));
    if (conMarca.isEmpty) return const SizedBox.shrink();

    final c = context.c;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppTheme.lg),
        const KSectionTitle('Tus mejores marcas'),
        ...conMarca.take(5).map((r) => Padding(
              padding: const EdgeInsets.only(bottom: AppTheme.xs),
              child: KCard(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.md, vertical: AppTheme.sm),
                child: Row(
                  children: [
                    Icon(Icons.emoji_events, size: 19, color: c.accent),
                    const SizedBox(width: AppTheme.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.exerciseName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  Theme.of(context).textTheme.titleSmall),
                          Text(
                            '${r.maxPeso.round()} kg × ${r.repsDelMaxPeso}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('${r.max1RM.round()} kg',
                            style: Theme.of(context).textTheme.titleMedium),
                        Text('1RM estimado',
                            style: Theme.of(context).textTheme.labelSmall),
                      ],
                    ),
                  ],
                ),
              ),
            )),
      ],
    );
  }

  int _racha() {
    final fechas = <DateTime>{
      ..._histGym.map((h) => DateUtils.dateOnly(h.completedAt)),
      ..._histRun.map((r) => DateUtils.dateOnly(r.completedAt)),
    }.toList()
      ..sort((a, b) => b.compareTo(a));

    if (fechas.isEmpty) return 0;
    final hoy = DateUtils.dateOnly(DateTime.now());
    if (hoy.difference(fechas.first).inDays > 1) return 0;

    var racha = 1;
    for (var i = 0; i < fechas.length - 1; i++) {
      if (fechas[i].difference(fechas[i + 1]).inDays == 1) {
        racha++;
      } else {
        break;
      }
    }
    return racha;
  }

  // ----------------------------------------------------------
  Widget _estaSemana() {
    final c = context.c;
    final hoy = DateTime.now();
    final lunes = DateUtils.dateOnly(hoy.subtract(Duration(days: hoy.weekday - 1)));

    final dias = List.generate(7, (i) => lunes.add(Duration(days: i)));
    final activos = <DateTime>{
      ..._histGym.map((h) => DateUtils.dateOnly(h.completedAt)),
      ..._histRun.map((r) => DateUtils.dateOnly(r.completedAt)),
    };

    const nombres = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

    return KCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Esta semana',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppTheme.sm),
          Row(
            children: List.generate(7, (i) {
              final entrenado = activos.contains(dias[i]);
              final esHoy = DateUtils.isSameDay(dias[i], hoy);
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: i == 6 ? 0 : 6),
                  child: Column(
                    children: [
                      Text(nombres[i],
                          style: Theme.of(context).textTheme.labelSmall),
                      const SizedBox(height: 6),
                      Container(
                        height: 38,
                        decoration: BoxDecoration(
                          color: entrenado ? c.accent : c.surfaceAlt,
                          borderRadius: BorderRadius.circular(10),
                          border: esHoy
                              ? Border.all(color: c.text, width: 1.5)
                              : null,
                        ),
                        child: entrenado
                            ? Icon(Icons.check,
                                size: 17, color: c.onAccent)
                            : null,
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------------
  Widget _historico() {
    if (!_hayHistorico) {
      return KCard(
        padding: const EdgeInsets.symmetric(
            vertical: AppTheme.lg, horizontal: AppTheme.md),
        child: Row(
          children: [
            Icon(Icons.history, size: 22, color: context.c.textMuted),
            const SizedBox(width: AppTheme.sm),
            Expanded(
              child: Text(
                'Aquí verás tus entrenamientos cuando completes el primero.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      );
    }

    final items = <_HistItem>[
      ..._histGym.map((h) => _HistItem(
            titulo: h.dayName,
            detalle: '${h.exercises} ejercicios · ${h.duracion}',
            fecha: h.completedAt,
            icono: Icons.fitness_center,
          )),
      // El titulo no puede ser la distancia: una sesion en cinta no la mide,
      // y la que el usuario declara al terminar es opcional, de modo que la
      // entrada aparecia como «0,00 km». Se titula por tanto con el tipo de
      // sesion y la distancia pasa al detalle, donde solo figura si existe.
      ..._histRun.map((r) {
        final km = r.distanceKm > 0 ? '${Numeros.dec(r.distanceKm, 2)} km' : null;
        return _HistItem(
          titulo: r.planType == null || r.planType!.isEmpty
              ? 'Carrera'
              : 'Sesión de plan',
          detalle: [
            if (km != null) km,
            r.formattedTime,
            '${r.caloriesBurned} kcal',
          ].join(' · '),
          fecha: r.completedAt,
          icono: Icons.directions_run,
        );
      }),
    ]..sort((a, b) => b.fecha.compareTo(a.fecha));

    return Column(
      children: items.take(8).map((i) {
        return Padding(
          padding: const EdgeInsets.only(bottom: AppTheme.xs),
          child: KCard(
            padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.md, vertical: AppTheme.sm),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: context.c.surfaceAlt,
                    borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                  ),
                  child: Icon(i.icono, size: 19, color: context.c.text),
                ),
                const SizedBox(width: AppTheme.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(i.titulo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall),
                      Text(i.detalle,
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
                Text(
                  Fechas.corto(i.fecha),
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _HistItem {
  final String titulo;
  final String detalle;
  final DateTime fecha;
  final IconData icono;
  const _HistItem({
    required this.titulo,
    required this.detalle,
    required this.fecha,
    required this.icono,
  });
}
