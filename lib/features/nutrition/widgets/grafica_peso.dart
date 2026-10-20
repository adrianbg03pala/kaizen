// Grafica de evolucion del peso: linea de tendencia suavizada sobre los
// pesajes reales, con rejilla y etiquetas de rango.

import 'package:flutter/material.dart';
import '../../../core/models/nutrition.dart';
import '../../../core/utils/numeros.dart';

// ============================================================
//  GRÁFICA DE PESO
// ============================================================
class GraficaPeso extends CustomPainter {
  final List<({DateTime fecha, double kg})> serie;
  final List<WeightLog> crudos;
  final Color linea;
  final Color punto;
  final Color rejilla;
  final Color texto;

  GraficaPeso({
    required this.serie,
    required this.crudos,
    required this.linea,
    required this.punto,
    required this.rejilla,
    required this.texto,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (serie.length < 2) return;

    const margenIzq = 34.0;
    const margenAbajo = 16.0;
    final ancho = size.width - margenIzq;
    final alto = size.height - margenAbajo;

    final todos = [...serie.map((e) => e.kg), ...crudos.map((e) => e.kg)];
    var minKg = todos.reduce((a, b) => a < b ? a : b);
    var maxKg = todos.reduce((a, b) => a > b ? a : b);
    if ((maxKg - minKg).abs() < 1) {
      minKg -= 0.5;
      maxKg += 0.5;
    }
    final rango = maxKg - minKg;

    final t0 = serie.first.fecha.millisecondsSinceEpoch.toDouble();
    final t1 = serie.last.fecha.millisecondsSinceEpoch.toDouble();
    final dt = (t1 - t0).abs() < 1 ? 1.0 : t1 - t0;

    double x(DateTime f) =>
        margenIzq + (f.millisecondsSinceEpoch - t0) / dt * ancho;
    double y(double kg) => alto - (kg - minKg) / rango * alto;

    // Rejilla
    final lapizRejilla = Paint()
      ..color = rejilla
      ..strokeWidth = 1;
    for (var i = 0; i <= 2; i++) {
      final yy = alto * i / 2;
      canvas.drawLine(Offset(margenIzq, yy), Offset(size.width, yy),
          lapizRejilla);

      final valor = maxKg - rango * i / 2;
      final tp = TextPainter(
        text: TextSpan(
          text: Numeros.dec(valor, 1),
          style: TextStyle(fontSize: 9, color: texto),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, yy - 5));
    }

    // Pesajes reales, como puntos sueltos
    final lapizPunto = Paint()..color = punto.withValues(alpha: 0.55);
    for (final p in crudos) {
      if (p.fecha.isBefore(serie.first.fecha)) continue;
      canvas.drawCircle(Offset(x(p.fecha), y(p.kg)), 2.2, lapizPunto);
    }

    // Línea de tendencia
    final trazo = Path();
    for (var i = 0; i < serie.length; i++) {
      final p = Offset(x(serie[i].fecha), y(serie[i].kg));
      i == 0 ? trazo.moveTo(p.dx, p.dy) : trazo.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      trazo,
      Paint()
        ..color = linea
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Último punto destacado
    final ultimo = Offset(x(serie.last.fecha), y(serie.last.kg));
    canvas.drawCircle(ultimo, 4.5, Paint()..color = linea);
  }

  @override
  bool shouldRepaint(GraficaPeso old) =>
      old.serie.length != serie.length || old.linea != linea;
}
