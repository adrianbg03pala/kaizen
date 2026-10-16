import 'package:flutter_test/flutter_test.dart';
import 'package:kaizen_app/core/models/running_phase.dart';
import 'package:kaizen_app/core/data/running_plans.dart';

/// Pruebas del analizador de instrucciones de carrera.
///
/// Este componente tenia un fallo que dejaba sin fases a casi todas las
/// sesiones del plan: se separaban las frases por el caracter punto, y los
/// minutos decimales ("1.5 min") tambien lo llevan. Las pruebas de
/// "minutos decimales" cubren esa regresion.
void main() {
  group('Separacion de frases', () {
    test('un punto entre digitos no separa frases', () {
      final r = RunningInstructionsParser.parse(
          'Anda 5 min. Corre 1.5 min - anda 2 min (x2). Anda 2 min');

      // 1 calentamiento + 2 repeticiones de 2 fases + 1 enfriamiento
      expect(r.phases.length, 6);
      expect(r.bloques.length, 3);
    });

    test('los minutos decimales se leen enteros', () {
      final r = RunningInstructionsParser.parse('Corre 1.5 min');
      expect(r.phases.single.durationSeconds, 90);
    });

    test('acepta la coma como separador decimal', () {
      final r = RunningInstructionsParser.parse('Corre 2,5 min');
      expect(r.phases.single.durationSeconds, 150);
    });

    test('descarta la linea del total', () {
      final r = RunningInstructionsParser.parse('Anda 5 min. TOTAL: 5 min');
      expect(r.phases.length, 1);
    });
  });

  group('Repeticiones', () {
    test('multiplica las fases del bloque', () {
      final r = RunningInstructionsParser.parse(
          'Corre 1 min - anda 2 min (x6)');
      expect(r.phases.length, 12);
      expect(r.totalDurationSeconds, (1 + 2) * 6 * 60);
    });

    test('acepta el simbolo de multiplicacion', () {
      final r = RunningInstructionsParser.parse(
          'Corre 1 min - anda 1 min (×3)');
      expect(r.phases.length, 6);
    });

    test('sin marcador de repeticion, una sola vuelta', () {
      final r = RunningInstructionsParser.parse('Corre 1 min - anda 2 min');
      expect(r.phases.length, 2);
    });
  });

  group('Tipos de bloque', () {
    final r = RunningInstructionsParser.parse(
        'Anda 5 min. Corre 1 min - anda 2 min (x6). Anda 2 min');

    test('el primer bloque de andar es calentamiento', () {
      expect(r.bloques.first.tipo, TipoBloque.calentamiento);
    });

    test('el ultimo bloque de andar es enfriamiento', () {
      expect(r.bloques.last.tipo, TipoBloque.enfriamiento);
    });

    test('el bloque con repeticiones es el principal', () {
      expect(r.bloques[1].tipo, TipoBloque.principal);
      expect(r.bloques[1].repeticiones, 6);
    });
  });

  group('Posicion en el tiempo', () {
    final r = RunningInstructionsParser.parse(
        'Anda 5 min. Corre 1 min - anda 2 min (x2). Anda 2 min');

    test('la fase inicial es andar', () {
      expect(r.getPhaseAtTime(0)!.tipo, TipoActividad.andar);
    });

    test('a los 5 minutos y un segundo toca correr', () {
      expect(r.getPhaseAtTime(301)!.tipo, TipoActividad.correr);
    });

    test('el tiempo restante de la fase es correcto', () {
      expect(r.getRemainingTimeInPhase(0), 300);
      expect(r.getRemainingTimeInPhase(299), 1);
    });

    test('lo transcurrido dentro de la fase es correcto', () {
      expect(r.transcurridoEnFase(0), 0);
      expect(r.transcurridoEnFase(299), 299);
      expect(r.transcurridoEnFase(300), 0);
    });

    test('la fase siguiente es la que viene despues', () {
      expect(r.siguienteFase(0)!.tipo, TipoActividad.correr);
    });

    test('pasado el final no hay fase', () {
      expect(r.getPhaseAtTime(r.totalDurationSeconds + 1), isNull);
      expect(r.indiceEnTiempo(r.totalDurationSeconds + 1), -1);
    });
  });

  group('Texto sin instrucciones reconocibles', () {
    test('devuelve una sesion vacia en vez de fallar', () {
      final r = RunningInstructionsParser.parse('Corre lo que puedas');
      expect(r.vacia, isTrue);
      expect(r.phases, isEmpty);
    });

    test('la cadena vacia no rompe', () {
      expect(RunningInstructionsParser.parse('').vacia, isTrue);
    });
  });

  group('Coherencia de los planes reales', () {
    test('todas las sesiones producen fases', () {
      final sinFases = <String>[];
      for (final plan in RunningPlansData.plans) {
        for (final semana in plan.semanas) {
          for (final sesion in semana.sessions) {
            final r = RunningInstructionsParser.parse(sesion.instrucciones);
            if (r.vacia) sinFases.add(sesion.instrucciones);
          }
        }
      }
      expect(sinFases, isEmpty,
          reason: 'Estas sesiones no se han podido analizar:\n'
              '${sinFases.join("\n")}');
    });

    test('la duracion declarada coincide con la suma de las fases', () {
      final descuadres = <String>[];
      for (final plan in RunningPlansData.plans) {
        for (final semana in plan.semanas) {
          for (final sesion in semana.sessions) {
            final r = RunningInstructionsParser.parse(sesion.instrucciones);
            if (r.vacia) continue;
            if ((r.minutosTotales - sesion.duracion).abs() > 1) {
              descuadres.add('${sesion.duracion} min declarados frente a '
                  '${r.minutosTotales} reales: ${sesion.instrucciones}');
            }
          }
        }
      }
      expect(descuadres, isEmpty,
          reason: 'Sesiones con la duracion mal calculada:\n'
              '${descuadres.take(5).join("\n")}');
    });

    test('ninguna sesion dura menos de 5 minutos', () {
      for (final plan in RunningPlansData.plans) {
        for (final semana in plan.semanas) {
          for (final sesion in semana.sessions) {
            expect(sesion.duracion, greaterThanOrEqualTo(5),
                reason: 'Sesion demasiado corta: ${sesion.instrucciones}');
          }
        }
      }
    });
  });
}
