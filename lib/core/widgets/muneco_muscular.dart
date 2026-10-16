import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Silueta humana que ilumina los músculos trabajados por un ejercicio.
///
/// Se dibuja con CustomPainter, sin imágenes ni dependencias externas.
/// [principales] se pintan con el color de acento, [secundarios] atenuados.
class MunecoMuscular extends StatelessWidget {
  final List<String> principales;
  final List<String> secundarios;
  final double alto;

  /// true = de frente, false = de espaldas.
  /// Si es null, elige la vista según los músculos trabajados.
  final bool? frente;

  const MunecoMuscular({
    super.key,
    required this.principales,
    this.secundarios = const [],
    this.alto = 190,
    this.frente,
  });

  /// Músculos que solo se ven por detrás
  static const _detras = {
    'espalda_dorsal',
    'espalda_baja',
    'trapecio',
    'isquiotibiales',
    'glúteos',
    'gluteos',
    'pantorrillas',
    'triceps',
    'abductores',
  };

  bool get _vistaTrasera {
    if (frente != null) return !frente!;
    if (principales.isEmpty) return false;
    return _detras.contains(principales.first.toLowerCase());
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SizedBox(
      height: alto,
      width: alto * 0.52,
      child: CustomPaint(
        painter: _MunecoPainter(
          principales: principales.map((e) => e.toLowerCase()).toSet(),
          secundarios: secundarios.map((e) => e.toLowerCase()).toSet(),
          trasera: _vistaTrasera,
          base: c.surfaceAlt,
          borde: c.border,
          acento: c.accent,
          acentoSuave: c.accentSoft,
        ),
      ),
    );
  }
}

class _MunecoPainter extends CustomPainter {
  final Set<String> principales;
  final Set<String> secundarios;
  final bool trasera;
  final Color base;
  final Color borde;
  final Color acento;
  final Color acentoSuave;

  _MunecoPainter({
    required this.principales,
    required this.secundarios,
    required this.trasera,
    required this.base,
    required this.borde,
    required this.acento,
    required this.acentoSuave,
  });

  bool _activo(List<String> ids) => ids.any(principales.contains);
  bool _secundario(List<String> ids) => ids.any(secundarios.contains);

  Paint _relleno(List<String> ids) {
    final p = Paint()..style = PaintingStyle.fill;
    if (_activo(ids)) {
      p.color = acento;
    } else if (_secundario(ids)) {
      p.color = acentoSuave;
    } else {
      p.color = base;
    }
    return p;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Escala relativa: el muñeco se dibuja sobre una rejilla 100 x 190
    double x(double v) => v / 100 * w;
    double y(double v) => v / 190 * h;

    final linea = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = borde;

    void figura(Path path, List<String> ids) {
      canvas.drawPath(path, _relleno(ids));
      canvas.drawPath(path, linea);
    }

    RRect caja(double l, double t, double r, double b, double radio) =>
        RRect.fromRectAndRadius(
          Rect.fromLTRB(x(l), y(t), x(r), y(b)),
          Radius.circular(radio),
        );

    void bloque(double l, double t, double r, double b, double radio,
        List<String> ids) {
      final rr = caja(l, t, r, b, radio);
      canvas.drawRRect(rr, _relleno(ids));
      canvas.drawRRect(rr, linea);
    }

    // ---------- CABEZA Y CUELLO ----------
    canvas.drawCircle(Offset(x(50), y(13)), x(9.5), Paint()..color = base);
    canvas.drawCircle(Offset(x(50), y(13)), x(9.5), linea);
    bloque(45, 21, 55, 27, 2, ['cuello']);

    if (!trasera) {
      // ================= VISTA FRONTAL =================

      // Hombros (deltoides)
      bloque(20, 28, 34, 44, 6, ['hombros']);
      bloque(66, 28, 80, 44, 6, ['hombros']);

      // Pecho
      final pecho = Path()
        ..moveTo(x(34), y(30))
        ..lineTo(x(66), y(30))
        ..lineTo(x(64), y(52))
        ..lineTo(x(36), y(52))
        ..close();
      figura(pecho, ['pecho']);

      // Abdomen
      bloque(38, 53, 62, 82, 4, ['core']);

      // Oblicuos
      bloque(31, 55, 37, 80, 3, ['oblicuos']);
      bloque(63, 55, 69, 80, 3, ['oblicuos']);

      // Bíceps
      bloque(18, 45, 30, 66, 5, ['biceps']);
      bloque(70, 45, 82, 66, 5, ['biceps']);

      // Antebrazos
      bloque(16, 67, 28, 90, 4, ['antebrazo']);
      bloque(72, 67, 84, 90, 4, ['antebrazo']);

      // Manos
      canvas.drawCircle(Offset(x(22), y(95)), x(4.5), Paint()..color = base);
      canvas.drawCircle(Offset(x(78), y(95)), x(4.5), Paint()..color = base);

      // Cadera
      bloque(36, 83, 64, 95, 5, ['cadera']);

      // Cuádriceps
      bloque(36, 96, 48, 133, 6, ['cuadriceps']);
      bloque(52, 96, 64, 133, 6, ['cuadriceps']);

      // Aductores (cara interna)
      bloque(47, 97, 53, 125, 3, ['aductores']);

      // Rodillas
      bloque(37, 134, 47, 141, 3, ['rodilla']);
      bloque(53, 134, 63, 141, 3, ['rodilla']);

      // Espinillas / gemelos vistos de frente
      bloque(38, 142, 47, 175, 4, ['pantorrillas']);
      bloque(53, 142, 62, 175, 4, ['pantorrillas']);
    } else {
      // ================= VISTA TRASERA =================

      // Trapecio
      final trapecio = Path()
        ..moveTo(x(50), y(26))
        ..lineTo(x(72), y(33))
        ..lineTo(x(62), y(48))
        ..lineTo(x(38), y(48))
        ..lineTo(x(28), y(33))
        ..close();
      figura(trapecio, ['trapecio']);

      // Hombro posterior
      bloque(20, 30, 32, 45, 6, ['hombros']);
      bloque(68, 30, 80, 45, 6, ['hombros']);

      // Dorsal
      final dorsal = Path()
        ..moveTo(x(34), y(46))
        ..lineTo(x(66), y(46))
        ..lineTo(x(62), y(72))
        ..lineTo(x(38), y(72))
        ..close();
      figura(dorsal, ['espalda_dorsal']);

      // Lumbares
      bloque(40, 73, 60, 85, 3, ['espalda_baja']);

      // Tríceps
      bloque(17, 46, 29, 67, 5, ['triceps']);
      bloque(71, 46, 83, 67, 5, ['triceps']);

      // Antebrazos
      bloque(15, 68, 27, 90, 4, ['antebrazo']);
      bloque(73, 68, 85, 90, 4, ['antebrazo']);

      canvas.drawCircle(Offset(x(21), y(95)), x(4.5), Paint()..color = base);
      canvas.drawCircle(Offset(x(79), y(95)), x(4.5), Paint()..color = base);

      // Glúteos
      bloque(35, 86, 49, 102, 7, ['glúteos', 'gluteos']);
      bloque(51, 86, 65, 102, 7, ['glúteos', 'gluteos']);

      // Abductores (cara externa)
      bloque(32, 88, 37, 115, 3, ['abductores']);
      bloque(63, 88, 68, 115, 3, ['abductores']);

      // Femoral
      bloque(36, 103, 48, 133, 6, ['isquiotibiales']);
      bloque(52, 103, 64, 133, 6, ['isquiotibiales']);

      // Gemelos
      bloque(37, 138, 47, 172, 5, ['pantorrillas']);
      bloque(53, 138, 63, 172, 5, ['pantorrillas']);
    }

    // Pies
    bloque(35, 176, 48, 183, 3, ['pie']);
    bloque(52, 176, 65, 183, 3, ['pie']);
  }

  @override
  bool shouldRepaint(_MunecoPainter old) =>
      old.principales != principales ||
      old.secundarios != secundarios ||
      old.trasera != trasera ||
      old.acento != acento ||
      old.base != base;
}
