import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kaizen_ui.dart';
import '../../../core/models/gym_profile.dart';
import '../../../core/models/set_log.dart';
import '../../../core/services/gym_service.dart';
import '../../../core/services/set_log_service.dart';
import '../widgets/serie_en_curso.dart';
import '../widgets/tabla_series.dart';
import '../widgets/anatomia_ejercicio.dart';
import '../widgets/lista_por_musculo.dart';
import '../widgets/dialogo_sustitucion.dart';
import '../widgets/dialogo_resumen.dart';
import '../../../core/utils/numeros.dart';

/// Sesión de gimnasio en curso.
///
/// Cada serie se registra con el peso y las repeticiones reales. Se
/// autorrellena con lo que hiciste la última vez y al terminar se
/// detectan los récords batidos.
class GymWorkoutScreen extends StatefulWidget {
  final GymPlan plan;
  final GymDay day;
  final Map<String, GymExercise> exercisesMap;

  const GymWorkoutScreen({
    super.key,
    required this.plan,
    required this.day,
    required this.exercisesMap,
  });

  @override
  State<GymWorkoutScreen> createState() => _GymWorkoutScreenState();
}

class _GymWorkoutScreenState extends State<GymWorkoutScreen> {
  late List<GymPlanExercise> _ejercicios;

  /// Series por ejercicio
  late List<List<SerieEnCurso>> _series;

  /// Lo que hizo la última vez, por ejercicio
  Map<String, List<SetLog>> _anterior = {};

  int _indice = 0;
  bool _cargandoHistorial = true;
  bool _guardando = false;

  List<String> _equipamiento = const ['Gimnasio'];

  final DateTime _inicio = DateTime.now();
  Timer? _reloj;
  Duration _transcurrido = Duration.zero;

  Timer? _descanso;
  int _segundosDescanso = 0;

  @override
  void initState() {
    super.initState();
    _ejercicios = List.from(widget.day.exercises);
    _series = _ejercicios
        .map((e) => List.generate(e.series, (_) => SerieEnCurso()))
        .toList();

    _reloj = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _transcurrido = DateTime.now().difference(_inicio));
      }
    });

    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) setState(() => _cargandoHistorial = false);
      return;
    }

    final perfil = await GymService.getGymProfile(user.uid);
    final anterior = await SetLogService.ultimasSesiones(
      user.uid,
      _ejercicios.map((e) => e.exerciseId).toList(),
    );

    if (!mounted) return;
    setState(() {
      if (perfil != null) _equipamiento = perfil.equipamiento;
      _anterior = anterior;
      _cargandoHistorial = false;
      _autorrellenar();
    });
  }

  /// Pone en cada casilla lo que hiciste la última vez
  void _autorrellenar() {
    for (var i = 0; i < _ejercicios.length; i++) {
      final previas = _anterior[_ejercicios[i].exerciseId];
      if (previas == null || previas.isEmpty) continue;
      for (var s = 0; s < _series[i].length; s++) {
        if (_series[i][s].hecha) continue;
        final ref = s < previas.length ? previas[s] : previas.last;
        if (ref.peso > 0) {
          // Con coma, igual que la columna "anterior" que tiene al lado.
          // Se puede porque SerieEnCurso.pesoNum normaliza la coma a punto
          // antes de parsear, de modo que el usuario puede escribir
          // indistintamente 72,5 o 72.5.
          _series[i][s].peso.text = Numeros.limpio(ref.peso, 1);
        }
        _series[i][s].reps.text = '${ref.reps}';
      }
    }
  }

  @override
  void dispose() {
    _reloj?.cancel();
    _descanso?.cancel();
    for (final lista in _series) {
      for (final s in lista) {
        s.dispose();
      }
    }
    super.dispose();
  }

  // ==========================================================
  String get _tiempo {
    final m = _transcurrido.inMinutes;
    final s = _transcurrido.inSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  int get _seriesHechas =>
      _series.fold<int>(0, (t, l) => t + l.where((s) => s.hecha).length);

  int get _totalSeries => _series.fold<int>(0, (t, l) => t + l.length);

  double get _volumenSesion {
    var v = 0.0;
    for (final lista in _series) {
      for (final s in lista) {
        if (s.hecha) v += s.pesoNum * s.repsNum;
      }
    }
    return v;
  }

  int _hechasDe(int i) => _series[i].where((s) => s.hecha).length;

  // ==========================================================
  void _marcarSerie(int indiceSerie) {
    final serie = _series[_indice][indiceSerie];

    if (serie.hecha) {
      setState(() => serie.hecha = false);
      return;
    }

    if (!serie.valida) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Escribe las repeticiones')),
      );
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => serie.hecha = true);
    _iniciarDescanso();

    // Si era la última serie del ejercicio, pasa al siguiente
    if (_hechasDe(_indice) >= _series[_indice].length &&
        _indice < _ejercicios.length - 1) {
      Future.delayed(const Duration(milliseconds: 450), () {
        if (mounted) setState(() => _indice++);
      });
    }
  }

  void _anadirSerie() {
    setState(() {
      final ultima = _series[_indice].isEmpty ? null : _series[_indice].last;
      _series[_indice].add(SerieEnCurso(
        peso: ultima?.peso.text ?? '',
        reps: ultima?.reps.text ?? '',
      ));
    });
  }

  void _quitarSerie() {
    if (_series[_indice].length <= 1) return;
    setState(() => _series[_indice].removeLast().dispose());
  }

  void _iniciarDescanso() {
    _descanso?.cancel();
    final ej = widget.exercisesMap[_ejercicios[_indice].exerciseId];
    final segundos = (ej?.esCompuesto ?? false) ? 120 : 75;
    setState(() => _segundosDescanso = segundos);
    _descanso = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _segundosDescanso--);
      if (_segundosDescanso <= 0) t.cancel();
    });
  }

  // ==========================================================
  //  SUSTITUIR EJERCICIO
  // ==========================================================
  Future<void> _cambiarEjercicio() async {
    final actual = widget.exercisesMap[_ejercicios[_indice].exerciseId];
    if (actual == null) return;

    final opciones = GymService.alternativas(
      actual: actual,
      catalogo: widget.exercisesMap.values.toList(),
      equipamientoUsuario: _equipamiento,
      yaEnLaSesion: _ejercicios.map((e) => e.exerciseId).toSet(),
      cuantos: 2,
    );

    if (opciones.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No hay alternativas con tu material')),
      );
      return;
    }

    final elegido = await showDialog<GymExercise>(
      context: context,
      builder: (_) =>
          DialogoSustitucion(actual: actual, alternativas: opciones),
    );
    if (elegido == null || !mounted) return;

    setState(() {
      _ejercicios[_indice].exerciseId = elegido.id;
      for (final s in _series[_indice]) {
        s.hecha = false;
        s.peso.text = '';
        s.reps.text = '';
      }
    });

    // Autorrellenar con el histórico del ejercicio nuevo
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final previas = await SetLogService.ultimaSesion(user.uid, elegido.id);
      if (mounted && previas.isNotEmpty) {
        setState(() {
          _anterior[elegido.id] = previas;
          _autorrellenar();
        });
      }
    }
  }

  // ==========================================================
  //  TERMINAR
  // ==========================================================
  Future<void> _terminar() async {
    if (_guardando) return;
    setState(() => _guardando = true);

    final user = FirebaseAuth.instance.currentUser;
    var records = <String, List<TipoRecord>>{};

    if (user != null) {
      // Recopilar las series realmente hechas
      final logs = <SetLog>[];
      for (var i = 0; i < _ejercicios.length; i++) {
        final ej = widget.exercisesMap[_ejercicios[i].exerciseId];
        var n = 0;
        for (final s in _series[i]) {
          if (!s.hecha) continue;
          n++;
          logs.add(SetLog(
            id: '',
            exerciseId: _ejercicios[i].exerciseId,
            exerciseName: ej?.name ?? _ejercicios[i].exerciseId,
            serie: n,
            peso: s.pesoNum,
            reps: s.repsNum,
            fecha: DateTime.now(),
            planId: widget.plan.planId,
            dayId: widget.day.dayId,
          ));
        }
      }

      try {
        records = await SetLogService.guardarSesion(user.uid, logs);
      } catch (e) {
        debugPrint('Error guardando series: $e');
      }

      // Guardar los cambios de ejercicio en el plan
      for (var i = 0; i < widget.day.exercises.length; i++) {
        widget.day.exercises[i].exerciseId = _ejercicios[i].exerciseId;
      }

      try {
        await GymService.completeDay(
          uid: user.uid,
          plan: widget.plan,
          dayId: widget.day.dayId,
          ejerciciosHechos:
              List.generate(_ejercicios.length, _hechasDe)
                  .where((n) => n > 0)
                  .length,
          segundos: _transcurrido.inSeconds,
        );
      } catch (e) {
        debugPrint('Error guardando sesión: $e');
      }
    }

    if (!mounted) return;
    setState(() => _guardando = false);

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => DialogoResumen(
        dia: widget.day.name,
        series: _seriesHechas,
        volumen: _volumenSesion,
        tiempo: _tiempo,
        records: records,
        nombres: {
          for (final e in _ejercicios)
            e.exerciseId:
                widget.exercisesMap[e.exerciseId]?.name ?? e.exerciseId
        },
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  Future<bool> _confirmarSalida() async {
    if (_seriesHechas == 0) return true;
    final salir = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('¿Salir del entrenamiento?'),
        content: Text(
            'Perderás las $_seriesHechas series que llevas registradas.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogCtx, false),
              child: const Text('Seguir')),
          TextButton(
              onPressed: () => Navigator.pop(dialogCtx, true),
              child:
                  Text('Salir', style: TextStyle(color: context.c.error))),
        ],
      ),
    );
    return salir ?? false;
  }

  // ==========================================================
  @override
  Widget build(BuildContext context) {
    if (_ejercicios.isEmpty) {
      return Scaffold(
        appBar: AppBar(),
        body: const KEmptyState(
          icon: Icons.fitness_center,
          title: 'Sin ejercicios',
          message: 'Este día no tiene ejercicios asignados.',
        ),
      );
    }

    final planEx = _ejercicios[_indice];
    final ex = widget.exercisesMap[planEx.exerciseId];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final salir = await _confirmarSalida();
        if (!salir || !context.mounted) return;
        Navigator.pop(context);
      },
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: Column(
            children: [
              _cabecera(),
              Expanded(
                child: ex == null
                    ? const KEmptyState(
                        icon: Icons.help_outline,
                        title: 'Ejercicio no encontrado',
                        message: 'No hemos podido cargar los datos.',
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(AppTheme.lg,
                            AppTheme.lg, AppTheme.lg, AppTheme.lg),
                        children: [
                          _tituloEjercicio(ex, planEx),
                          const SizedBox(height: AppTheme.md),
                          TablaSeries(
                            series: _series[_indice],
                            previas:
                                _anterior[planEx.exerciseId] ?? const <SetLog>[],
                            repsObjetivo: planEx.reps,
                            onMarcar: _marcarSerie,
                            onAnadir: _anadirSerie,
                            onQuitar: _quitarSerie,
                          ),
                          if (_segundosDescanso > 0) ...[
                            const SizedBox(height: AppTheme.sm),
                            _bloqueDescanso(),
                          ],
                          const SizedBox(height: AppTheme.md),
                          AnatomiaEjercicio(ejercicio: ex),
                          if (ex.instrucciones.isNotEmpty) ...[
                            const SizedBox(height: AppTheme.md),
                            KCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Cómo hacerlo',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium),
                                  const SizedBox(height: AppTheme.xs),
                                  Text(ex.instrucciones,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: AppTheme.md),
                          ListaPorMusculo(
                            ejercicios: _ejercicios,
                            catalogo: widget.exercisesMap,
                            indice: _indice,
                            seriesPorEjercicio:
                                _series.map((s) => s.length).toList(),
                            hechasPorEjercicio: List.generate(
                                _ejercicios.length, _hechasDe),
                            onSeleccionar: (i) => setState(() => _indice = i),
                          ),
                        ],
                      ),
              ),
              _barraInferior(),
            ],
          ),
        ),
      ),
    );
  }

  // ----------------------------------------------------------
  //  TABLA DE SERIES
  // ----------------------------------------------------------
  Widget _tituloEjercicio(GymExercise ex, GymPlanExercise planEx) {
    final c = context.c;
    final previas = _anterior[planEx.exerciseId];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            KBadge(Musculos.nombre(planEx.musculo), icon: Icons.my_location),
            const SizedBox(width: 6),
            KBadge(
              ex.esCompuesto ? 'Compuesto' : 'Aislamiento',
              background: c.surfaceAlt,
              foreground: c.textSecondary,
            ),
            const Spacer(),
            GestureDetector(
              onTap: _cambiarEjercicio,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: c.surfaceAlt,
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                  border: Border.all(color: c.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.swap_horiz, size: 15, color: c.text),
                    const SizedBox(width: 4),
                    Text('Cambiar',
                        style: Theme.of(context)
                            .textTheme
                            .labelMedium
                            ?.copyWith(
                                color: c.text,
                                fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.sm),
        Text(ex.name, style: Theme.of(context).textTheme.displaySmall),
        const SizedBox(height: 6),
        Row(
          children: [
            Icon(Icons.fitness_center, size: 15, color: c.textSecondary),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                _cargandoHistorial
                    ? ex.equipamientoText
                    : previas == null || previas.isEmpty
                        ? '${ex.equipamientoText} · primera vez'
                        : '${ex.equipamientoText} · última vez '
                            '${previas.first.resumen}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _cabecera() {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.fromLTRB(
          AppTheme.md, AppTheme.sm, AppTheme.md, AppTheme.sm),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () async {
                  if (await _confirmarSalida() && mounted) {
                    Navigator.pop(context);
                  }
                },
                icon: const Icon(Icons.close),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text('$_tiempo  ·  $_seriesHechas/$_totalSeries series',
                        style: Theme.of(context).textTheme.titleMedium),
                    Text(
                      _volumenSesion > 0
                          ? '${_volumenSesion.round()} kg levantados'
                          : 'Ejercicio ${_indice + 1} de ${_ejercicios.length}',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _seriesHechas > 0 ? _terminar : null,
                icon: const Icon(Icons.flag_outlined),
                tooltip: 'Terminar',
              ),
            ],
          ),
          const SizedBox(height: 6),
          KSegmentedProgress(
            total: _ejercicios.length,
            completed: List.generate(_ejercicios.length, _hechasDe)
                .where((n) => n > 0)
                .length,
            height: 4,
          ),
        ],
      ),
    );
  }

  Widget _bloqueDescanso() {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.md, vertical: AppTheme.sm),
      decoration: BoxDecoration(
        color: c.accentSoft,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
      ),
      child: Row(
        children: [
          Icon(Icons.timer_outlined, size: 19, color: c.onAccentSoft),
          const SizedBox(width: AppTheme.xs),
          Expanded(
            child: Text('Descanso',
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(color: c.onAccentSoft)),
          ),
          Text('${_segundosDescanso}s',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(color: c.onAccentSoft)),
          const SizedBox(width: AppTheme.xs),
          GestureDetector(
            onTap: () {
              _descanso?.cancel();
              setState(() => _segundosDescanso = 0);
            },
            child: Icon(Icons.close, size: 17, color: c.onAccentSoft),
          ),
        ],
      ),
    );
  }

  Widget _barraInferior() {
    final c = context.c;
    final esUltimo = _indice >= _ejercicios.length - 1;

    return Container(
      padding: const EdgeInsets.fromLTRB(
          AppTheme.lg, AppTheme.sm, AppTheme.lg, AppTheme.md),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: Row(
        children: [
          if (_indice > 0) ...[
            SizedBox(
              width: 54,
              child: OutlinedButton(
                onPressed: () => setState(() => _indice--),
                style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 52)),
                child: const Icon(Icons.arrow_back, size: 19),
              ),
            ),
            const SizedBox(width: AppTheme.xs),
          ],
          Expanded(
            child: esUltimo
                ? ElevatedButton(
                    onPressed: _guardando ? null : _terminar,
                    child: _guardando
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child:
                                CircularProgressIndicator(strokeWidth: 2.2))
                        : const Text('Terminar sesión'),
                  )
                : OutlinedButton(
                    onPressed: () => setState(() => _indice++),
                    child: const Text('Siguiente ejercicio'),
                  ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
//  DIÁLOGO DE SUSTITUCIÓN
// ============================================================
