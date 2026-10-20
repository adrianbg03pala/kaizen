import 'package:flutter_test/flutter_test.dart';
import 'package:kaizen_app/core/models/set_log.dart';

/// Comprueba la estimación de una repetición máxima.
///
/// Referencias:
///   Epley, B. (1985). Poundage Chart. Boyd Epley Workout.
///   Brzycki, M. (1993). Strength testing: predicting a one-rep max
///   from reps-to-fatigue. JOPERD, 64(1), 88-90.
void main() {
  group('Estimador1RM', () {
    test('con una sola repetición el 1RM es el propio peso', () {
      expect(Estimador1RM.estimar(100, 1), 100);
      expect(Estimador1RM.epley(100, 1), 100);
      expect(Estimador1RM.brzycki(100, 1), 100);
    });

    test('Epley aplica la fórmula w · (1 + r/30)', () {
      // 100 kg × 10 reps -> 100 · (1 + 10/30) = 133,33
      expect(Estimador1RM.epley(100, 10), closeTo(133.33, 0.01));
    });

    test('Brzycki aplica la fórmula w · 36/(37-r)', () {
      // 100 kg × 10 reps -> 100 · 36/27 = 133,33
      expect(Estimador1RM.brzycki(100, 10), closeTo(133.33, 0.01));
    });

    test('las dos fórmulas coinciden en 10 repeticiones', () {
      expect(
        Estimador1RM.epley(80, 10),
        closeTo(Estimador1RM.brzycki(80, 10), 0.01),
      );
    });

    test('el 1RM estimado siempre es mayor o igual que el peso movido', () {
      for (var reps = 1; reps <= 15; reps++) {
        expect(Estimador1RM.estimar(60, reps), greaterThanOrEqualTo(60));
      }
    });

    test('a más repeticiones con el mismo peso, mayor 1RM estimado', () {
      var anterior = 0.0;
      for (var reps = 1; reps <= 12; reps++) {
        final actual = Estimador1RM.estimar(70, reps);
        expect(actual, greaterThan(anterior));
        anterior = actual;
      }
    });

    test('devuelve cero con datos inválidos', () {
      expect(Estimador1RM.estimar(0, 10), 0);
      expect(Estimador1RM.estimar(100, 0), 0);
      expect(Estimador1RM.estimar(-50, 5), 0);
    });

    test('la estimación solo se considera fiable hasta 12 repeticiones', () {
      expect(Estimador1RM.esFiable(1), isTrue);
      expect(Estimador1RM.esFiable(12), isTrue);
      expect(Estimador1RM.esFiable(13), isFalse);
      expect(Estimador1RM.esFiable(0), isFalse);
    });

    test('pesoPara es la operación inversa de Epley', () {
      final unaRM = Estimador1RM.epley(100, 8);
      expect(Estimador1RM.pesoPara(unaRM, 8), closeTo(100, 0.01));
    });
  });

  group('SetLog', () {
    SetLog crear(double peso, int reps) => SetLog(
          id: 'x',
          exerciseId: 'gym_pecho_001',
          exerciseName: 'Press de Banca',
          serie: 1,
          peso: peso,
          reps: reps,
          fecha: DateTime(2026, 8, 26),
        );

    test('el volumen es peso por repeticiones', () {
      expect(crear(80, 10).volumen, 800);
    });

    test('la clave de día se formatea con ceros a la izquierda', () {
      final s = SetLog(
        id: 'x',
        exerciseId: 'a',
        exerciseName: 'a',
        serie: 1,
        peso: 50,
        reps: 5,
        fecha: DateTime(2026, 3, 7),
      );
      expect(s.dia, '2026-03-07');
    });

    test('el resumen omite el peso en ejercicios de peso corporal', () {
      expect(crear(0, 12).resumen, '12 reps');
      expect(crear(80, 10).resumen, '80 × 10');
      // Coma decimal: la aplicacion esta en espanol y todo numero que llega
      // a la interfaz pasa por Numeros, que usa la coma como separador.
      expect(crear(82.5, 8).resumen, '82,5 × 8');
    });
  });

  group('ExerciseRecord', () {
    SetLog serie(double peso, int reps) => SetLog(
          id: 'x',
          exerciseId: 'e1',
          exerciseName: 'Press',
          serie: 1,
          peso: peso,
          reps: reps,
          fecha: DateTime.now(),
        );

    test('la primera serie bate todas las marcas', () {
      final vacio = ExerciseRecord.vacio('e1', 'Press');
      final (record, batidos) = vacio.aplicar(serie(80, 10));

      expect(record.maxPeso, 80);
      expect(record.maxReps, 10);
      expect(record.maxVolumenSerie, 800);
      expect(batidos.length, 4);
    });

    test('más peso con menos reps solo bate el récord de peso', () {
      var record = ExerciseRecord.vacio('e1', 'Press');
      (record, _) = record.aplicar(serie(80, 10)); // 1RM ~106,7

      final (nuevo, batidos) = record.aplicar(serie(100, 2)); // 1RM ~106,7

      expect(nuevo.maxPeso, 100);
      expect(batidos, contains(TipoRecord.peso));
      expect(batidos, isNot(contains(TipoRecord.reps)));
      expect(nuevo.maxReps, 10, reason: 'las reps máximas no cambian');
    });

    test('repetir la misma serie no bate ninguna marca', () {
      var record = ExerciseRecord.vacio('e1', 'Press');
      (record, _) = record.aplicar(serie(80, 10));

      final (_, batidos) = record.aplicar(serie(80, 10));
      expect(batidos, isEmpty);
    });

    test('una serie peor no empeora el récord', () {
      var record = ExerciseRecord.vacio('e1', 'Press');
      (record, _) = record.aplicar(serie(100, 10));

      final (nuevo, batidos) = record.aplicar(serie(60, 5));
      expect(nuevo.maxPeso, 100);
      expect(nuevo.maxVolumenSerie, 1000);
      expect(batidos, isEmpty);
    });
  });
}
