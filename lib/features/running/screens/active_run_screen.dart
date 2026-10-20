import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kaizen_ui.dart';
import '../../../core/providers/running_provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/services/gps_service.dart';
import '../../../core/services/tts_service.dart';
import '../../../core/services/running_records_service.dart';
import '../../../core/services/completed_sessions_service.dart';
import '../../../core/models/running_phase.dart';
import '../../../core/models/running_record.dart';
import '../../../core/data/running_plans.dart';
import '../widgets/desglose_sesion.dart';
import '../widgets/dialogos_carrera.dart';
import '../../../core/utils/numeros.dart';

/// Carrera en curso. Se abre a pantalla completa (sin barra inferior)
/// y sigue registrando con la pantalla apagada.
class ActiveRunScreen extends ConsumerStatefulWidget {
  final Session? session;
  final int? weekNumber;
  final int? sessionNumber;
  final String? planId;

  const ActiveRunScreen({
    super.key,
    this.session,
    this.weekNumber,
    this.sessionNumber,
    this.planId,
  });

  @override
  ConsumerState<ActiveRunScreen> createState() => _ActiveRunScreenState();
}

class _ActiveRunScreenState extends ConsumerState<ActiveRunScreen>
    with WidgetsBindingObserver {
  Timer? _timer;
  StreamSubscription<Position>? _gps;
  RunningInstructions? _instrucciones;
  RunningPhase? _faseActual;
  bool _guardando = false;

  /// Segundos de cuenta atrás antes de cada cambio de fase.
  static const int _segundosCuentaAtras = 5;

  /// Segundos antes del cambio para el aviso de "prepárate".
  ///
  /// Deja hueco para que la frase termine antes de que empiecen los números.
  static const int _avisoPrevio = 9;

  /// Duración mínima de una fase para que tenga sentido avisar a la mitad.
  static const int _duracionMinimaParaMitad = 90;

  /// Fase en curso dentro de la secuencia plana. -1 si aún no ha empezado
  /// o si la sesión ya ha terminado.
  int _faseIndice = -1;
  bool _avisoMitadDado = false;
  bool _preparadoDado = false;
  int _cuentaAtrasDesde = 0;

  /// Calle o cinta. Se pregunta antes de arrancar.
  ModoCarrera _modo = ModoCarrera.calle;
  bool get _enCinta => _modo == ModoCarrera.cinta;

  // Reloj de pared: sobrevive a la pantalla apagada
  DateTime? _inicio;
  Duration _pausaTotal = Duration.zero;
  DateTime? _pausaDesde;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.session != null) {
      _instrucciones =
          RunningInstructionsParser.parse(widget.session!.instrucciones);
    }
    // El diálogo de modo necesita que el árbol esté montado, así que no se
    // puede lanzar desde initState.
    WidgetsBinding.instance.addPostFrameCallback((_) => _iniciar());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _gps?.cancel();
    // Los avisos se encolan, así que sin esto la voz seguiría hablando
    // después de salir de la carrera.
    TTSService.stop();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _sincronizar();
  }

  // ----------------------------------------------------------
  int _segundosReales() {
    if (_inicio == null) return 0;
    var pausa = _pausaTotal;
    if (_pausaDesde != null) {
      pausa += DateTime.now().difference(_pausaDesde!);
    }
    final d = DateTime.now().difference(_inicio!) - pausa;
    return d.isNegative ? 0 : d.inSeconds;
  }

  void _sincronizar() {
    final run = ref.read(runningProvider);
    if (!run.isRunning) return;
    final s = _segundosReales();
    if (s != run.elapsedSeconds) {
      ref.read(runningProvider.notifier).updateElapsedTime(s);
      _revisarFase(s);
    }
  }

  Future<void> _iniciar() async {
    // Primero, dónde se entrena: en cinta no hace falta GPS ni permisos.
    final modo = await elegirModoCarrera(context);
    if (modo == null) {
      if (mounted) Navigator.pop(context);
      return;
    }
    if (!mounted) return;
    setState(() => _modo = modo);

    try {
      await ref.read(runningProvider.notifier).startRun(conGps: !_enCinta);

      _inicio = DateTime.now();
      _pausaTotal = Duration.zero;
      _pausaDesde = null;
      if (_instrucciones != null && !_instrucciones!.vacia) {
        TTSService.inicioSesion(_instrucciones!.totalDurationSeconds);
      }

      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        final run = ref.read(runningProvider);
        if (run.isRunning && !run.isPaused) {
          final s = _segundosReales();
          ref.read(runningProvider.notifier).updateElapsedTime(s);
          _revisarFase(s);
        }
      });

      if (!_enCinta) {
        _gps = GPSService.getPositionStream().listen((pos) {
          final run = ref.read(runningProvider);
          if (run.isRunning && !run.isPaused) {
            ref.read(runningProvider.notifier).updatePosition(pos);
          }
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$e')));
      Navigator.pop(context);
    }
  }

  /// Avisos de la sesión, una vez por segundo.
  ///
  /// Cada fase produce tres avisos: el anuncio al empezar, uno a mitad de
  /// recorrido y la cuenta atrás de los últimos cinco segundos, que sirve
  /// para anticipar el cambio a la fase siguiente.
  void _revisarFase(int segundos) {
    final ins = _instrucciones;
    if (ins == null || ins.vacia) return;

    final indice = ins.indiceEnTiempo(segundos);

    // ---- Sesión terminada ----
    if (indice < 0) {
      if (_faseIndice >= 0) {
        _faseIndice = -1;
        setState(() => _faseActual = null);
        TTSService.finSesion();
      }
      return;
    }

    // ---- Cambio de fase ----
    if (indice != _faseIndice) {
      _faseIndice = indice;
      _avisoMitadDado = false;
      _preparadoDado = false;
      _cuentaAtrasDesde = 0;
      final fase = ins.phases[indice];
      setState(() => _faseActual = fase);
      TTSService.anunciarFase(fase);
      return;
    }

    final fase = ins.phases[indice];
    final restante = ins.getRemainingTimeInPhase(segundos);
    final transcurrido = ins.transcurridoEnFase(segundos);
    final siguiente = ins.siguienteFase(segundos);

    // ---- Aviso previo ----
    // Va antes de la cuenta atrás, no a la vez: "Prepárate para correr"
    // tarda unos dos segundos en leerse, y si empezara junto al "cinco" los
    // números sonarían con retraso respecto al reloj.
    if (siguiente != null &&
        !_preparadoDado &&
        restante <= _avisoPrevio &&
        restante > _segundosCuentaAtras) {
      _preparadoDado = true;
      TTSService.preparate(siguiente);
      return;
    }

    // ---- Cuenta atrás ----
    if (siguiente != null && restante <= _segundosCuentaAtras && restante > 0) {
      if (restante != _cuentaAtrasDesde) {
        _cuentaAtrasDesde = restante;
        TTSService.cuentaAtras(restante);
      }
      return;
    }

    // ---- Aviso a mitad de fase ----
    // Solo en fases con margen suficiente: por debajo de minuto y medio, la
    // mitad cae demasiado cerca del aviso previo y se amontonan.
    if (!_avisoMitadDado &&
        fase.durationSeconds >= _duracionMinimaParaMitad &&
        transcurrido >= fase.durationSeconds ~/ 2) {
      _avisoMitadDado = true;
      TTSService.mitadDeFase(fase);
    }
  }

  void _pausarReanudar() {
    final run = ref.read(runningProvider);
    if (run.isPaused) {
      if (_pausaDesde != null) {
        _pausaTotal += DateTime.now().difference(_pausaDesde!);
        _pausaDesde = null;
      }
      ref.read(runningProvider.notifier).resumeRun();
      TTSService.speak('Carrera reanudada');
    } else {
      _pausaDesde = DateTime.now();
      ref.read(runningProvider.notifier).pauseRun();
      TTSService.speak('Carrera pausada');
    }
  }

  Future<void> _terminar() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('¿Terminar la carrera?'),
        content: const Text('Guardaremos tu actividad.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogCtx, false),
              child: const Text('Seguir corriendo')),
          TextButton(
              onPressed: () => Navigator.pop(dialogCtx, true),
              child: const Text('Terminar')),
        ],
      ),
    );
    if (ok != true) return;

    // En cinta no hay GPS: la distancia la aporta el usuario para poder
    // calcular el ritmo y las calorías.
    if (_enCinta && mounted) {
      final km = await pedirDistanciaCinta(
        context,
        segundos: ref.read(runningProvider).elapsedSeconds,
      );
      if (km != null) {
        ref.read(runningProvider.notifier).setDistanciaManual(km);
      }
    }

    await _guardar();
  }

  Future<void> _guardar() async {
    if (_guardando) return;
    setState(() => _guardando = true);

    try {
      final run = ref.read(runningProvider);
      final user = ref.read(authStateProvider).whenData((u) => u).value;
      if (user == null) throw Exception('Sesión no iniciada');

      await RunningRecordsService.saveRunningRecord(RunningRecord(
        id: '',
        uid: user.uid,
        distanceKm: run.distanceKm,
        totalSeconds: run.elapsedSeconds,
        averagePacePerKm: run.averagePace,
        caloriesBurned: run.calories,
        completedAt: DateTime.now(),
        planType: widget.session?.instrucciones,
      ));

      if (widget.weekNumber != null &&
          widget.sessionNumber != null &&
          widget.planId != null) {
        await CompletedSessionsService.markSessionCompleted(
          uid: user.uid,
          planId: widget.planId!,
          weekNumber: widget.weekNumber!,
          sessionNumber: widget.sessionNumber!,
        );
      }

      ref.read(runningProvider.notifier).cancelRun();
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Carrera guardada')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _guardando = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('No se pudo guardar: $e')));
    }
  }

  Future<bool> _confirmarSalida() async {
    final salir = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('¿Abandonar la carrera?'),
        content: const Text('Perderás los datos de esta sesión.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogCtx, false),
              child: const Text('Seguir')),
          TextButton(
            onPressed: () {
              ref.read(runningProvider.notifier).cancelRun();
              Navigator.pop(dialogCtx, true);
            },
            child: Text('Abandonar',
                style: TextStyle(color: context.c.error)),
          ),
        ],
      ),
    );
    return salir ?? false;
  }

  // ----------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final run = ref.watch(runningProvider);
    final c = context.c;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final salir = await _confirmarSalida();
        if (!salir || !context.mounted) return;
        Navigator.pop(context);
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              // ---- Cabecera ----
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.xs, vertical: AppTheme.xs),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () async {
                        final salir = await _confirmarSalida();
                        if (!salir || !context.mounted) return;
                        Navigator.pop(context);
                      },
                      icon: const Icon(Icons.close),
                    ),
                    Expanded(
                      child: Text(
                        widget.weekNumber != null
                            ? 'Semana ${widget.weekNumber} · Sesión ${widget.sessionNumber}'
                            : 'Carrera libre',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.lg, vertical: AppTheme.xs),
                  child: Column(
                    children: [
                      // ---- Fase actual ----
                      if (_faseActual != null)
                        KFeatureCard(
                          child: Column(
                            children: [
                              Text(
                                'AHORA',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                        color: c.onFeatureMuted,
                                        letterSpacing: 1),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _faseActual!.tipo == TipoActividad.correr
                                    ? 'Corre'
                                    : 'Camina',
                                style: Theme.of(context)
                                    .textTheme
                                    .displayMedium
                                    ?.copyWith(color: c.accent),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _faseActual!.description,
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(color: c.onFeatureMuted),
                              ),
                            ],
                          ),
                        ),

                      const SizedBox(height: AppTheme.lg),

                      // ---- Cronómetro ----
                      Text(
                        _formato(run.elapsedSeconds),
                        style: Theme.of(context)
                            .textTheme
                            .displayLarge
                            ?.copyWith(
                              fontSize: 68,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -2,
                            ),
                      ),
                      Text('tiempo',
                          style: Theme.of(context).textTheme.labelSmall),

                      const SizedBox(height: AppTheme.lg),

                      // ---- Métricas ----
                      Row(
                        children: [
                          Expanded(
                            child: KStat(
                              value: _enCinta
                                  ? '--'
                                  : Numeros.dec(run.distanceKm, 2),
                              label: 'km',
                            ),
                          ),
                          const SizedBox(width: AppTheme.xs),
                          Expanded(
                            child: KStat(
                              value: !_enCinta && run.averagePace > 0
                                  ? _ritmo(run.averagePace)
                                  : '--:--',
                              label: 'min/km',
                            ),
                          ),
                          const SizedBox(width: AppTheme.xs),
                          Expanded(
                            child: KStat(
                              value: _enCinta ? '--' : '${run.calories}',
                              label: 'kcal',
                            ),
                          ),
                        ],
                      ),

                      // ---- Desglose de la sesión ----
                      if (_instrucciones != null && !_instrucciones!.vacia) ...[
                        const SizedBox(height: AppTheme.lg),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text('Sesión',
                              style:
                                  Theme.of(context).textTheme.titleMedium),
                        ),
                        const SizedBox(height: AppTheme.xs),
                        DesgloseSesion(
                          instrucciones: _instrucciones!,
                          faseActual: _faseIndice >= 0 ? _faseIndice : null,
                        ),
                      ],

                      const SizedBox(height: AppTheme.md),

                      // ---- Aviso de segundo plano ----
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppTheme.sm, vertical: AppTheme.xs),
                        decoration: BoxDecoration(
                          color: c.surfaceAlt,
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusMedium),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.lock_outline,
                                size: 16, color: c.textSecondary),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Puedes apagar la pantalla, seguimos registrando',
                                style:
                                    Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ---- Controles ----
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    AppTheme.lg, AppTheme.xs, AppTheme.lg, AppTheme.md),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pausarReanudar,
                        icon: Icon(
                          run.isPaused
                              ? Icons.play_arrow_rounded
                              : Icons.pause_rounded,
                          size: 21,
                        ),
                        label: Text(run.isPaused ? 'Reanudar' : 'Pausar'),
                      ),
                    ),
                    const SizedBox(width: AppTheme.xs),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _guardando ? null : _terminar,
                        child: _guardando
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2.2),
                              )
                            : const Text('Terminar'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formato(int segundos) {
    final h = segundos ~/ 3600;
    final m = (segundos % 3600) ~/ 60;
    final s = segundos % 60;
    final mm = m.toString().padLeft(2, '0');
    final ss = s.toString().padLeft(2, '0');
    return h > 0 ? '$h:$mm:$ss' : '$mm:$ss';
  }

  String _ritmo(double minPorKm) {
    final m = minPorKm.floor();
    final s = ((minPorKm - m) * 60).round();
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}
