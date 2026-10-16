// Tarjeta de pasos del dia.
//
// Se oculta sola cuando el movil no tiene sensor de pasos o el usuario no
// concede el permiso: es preferible que la pantalla se vea normal a dejar un
// bloque muerto que no se puede arreglar.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kaizen_ui.dart';
import '../../../core/services/pasos_service.dart';
import '../../../core/services/pasos_historico_service.dart';

class TarjetaPasos extends StatefulWidget {
  final int objetivo;

  const TarjetaPasos({
    super.key,
    this.objetivo = PasosService.objetivoPorDefecto,
  });

  @override
  State<TarjetaPasos> createState() => _TarjetaPasosState();
}

class _TarjetaPasosState extends State<TarjetaPasos> {
  StreamSubscription<int>? _sub;

  int _pasos = 0;

  /// Pasos de los últimos siete días, para la fila de barras.
  List<RegistroPasos> _semana = [];

  /// Null mientras se comprueba el permiso; false si no hay sensor o el
  /// usuario lo ha denegado, en cuyo caso la tarjeta no se pinta.
  bool? _disponible;

  @override
  void initState() {
    super.initState();
    _arrancar();
  }

  @override
  void dispose() {
    _sub?.cancel();
    // Al salir se guarda el total aunque no toque por el limitador, para no
    // perder los pasos del último tramo.
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null && _pasos > 0) {
      PasosHistoricoService.guardarHoy(uid, _pasos, forzar: true);
    }
    super.dispose();
  }

  Future<void> _arrancar() async {
    final permiso = await PasosService.tienePermiso()
        ? true
        : await PasosService.pedirPermiso();

    if (!permiso) {
      if (mounted) setState(() => _disponible = false);
      return;
    }

    // El sensor solo emite al detectar movimiento: si el usuario abre la
    // aplicacion sentado, sin esto la tarjeta se quedaria en cero.
    final ultimo = await PasosService.ultimoValorConocido();
    if (mounted) setState(() => _pasos = ultimo);

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      final semana = await PasosHistoricoService.historico(uid, dias: 7);
      if (mounted) setState(() => _semana = semana);
    }

    _sub = PasosService.pasosDeHoy().listen(
      (pasos) {
        if (!mounted) return;
        setState(() {
          _pasos = pasos;
          _disponible = true;
        });
        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid != null) PasosHistoricoService.guardarHoy(uid, pasos);
      },
      onError: (e) {
        // Sin sensor de pasos en el dispositivo.
        if (mounted) setState(() => _disponible = false);
      },
    );

    // Si ya teniamos un valor de hoy, se muestra aunque el sensor todavia no
    // haya emitido nada.
    if (mounted && ultimo > 0) setState(() => _disponible = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_disponible != true) return const SizedBox.shrink();

    final c = context.c;
    final progreso =
        widget.objetivo == 0 ? 0.0 : (_pasos / widget.objetivo).clamp(0.0, 1.0);
    final restantes = widget.objetivo - _pasos;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.sm),
      child: KCard(
        child: Column(
          children: [
            Row(
              children: [
            SizedBox(
              width: 54,
              height: 54,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 54,
                    height: 54,
                    child: CircularProgressIndicator(
                      value: progreso,
                      strokeWidth: 5,
                      backgroundColor: c.surfaceAlt,
                      valueColor: AlwaysStoppedAnimation(c.accent),
                    ),
                  ),
                  Icon(Icons.directions_walk, size: 22, color: c.text),
                ],
              ),
            ),
            const SizedBox(width: AppTheme.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Pasos de hoy',
                      style: Theme.of(context).textTheme.labelMedium),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(_conSeparador(_pasos),
                          style: Theme.of(context).textTheme.headlineMedium),
                      const SizedBox(width: 5),
                      Text('/ ${_conSeparador(widget.objetivo)}',
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                  Text(
                    restantes > 0
                        ? 'Te faltan ${_conSeparador(restantes)}'
                        : 'Objetivo cumplido',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: restantes > 0 ? c.textSecondary : c.success,
                        ),
                  ),
                ],
              ),
                ),
              ],
            ),
            if (_semana.length >= 2) ...[
              const SizedBox(height: AppTheme.md),
              _BarrasSemana(dias: _semana, objetivo: widget.objetivo),
            ],
          ],
        ),
      ),
    );
  }

  /// 10000 -> "10.000"
  static String _conSeparador(int n) {
    final s = n.toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
      b.write(s[i]);
    }
    return b.toString();
  }
}

/// Barras de los últimos siete días.
///
/// Las de los días que llegaron al objetivo se pintan en el color de acento;
/// el resto en gris. Es la forma más barata de dar sentido al histórico sin
/// añadir otra pantalla.
class _BarrasSemana extends StatelessWidget {
  final List<RegistroPasos> dias;
  final int objetivo;

  const _BarrasSemana({required this.dias, required this.objetivo});

  static const _iniciales = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final maximo = dias
        .map((d) => d.pasos)
        .fold<int>(objetivo, (a, b) => b > a ? b : a);

    return SizedBox(
      height: 46,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: dias.map((d) {
          final alto = maximo == 0 ? 0.0 : (d.pasos / maximo) * 30;
          final cumplido = d.pasos >= objetivo;

          return Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Container(
                  height: alto < 2 ? 2 : alto,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: cumplido ? c.accent : c.surfaceAlt,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _iniciales[d.fecha.weekday - 1],
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}
