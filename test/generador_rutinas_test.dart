import 'package:flutter_test/flutter_test.dart';
import 'package:kaizen_app/core/models/gym_profile.dart';
import 'package:kaizen_app/core/services/gym_service.dart';

/// Comprueba que el generador programa como debe:
/// sin repetir ejercicios, con compuestos antes que aislamiento y
/// sin dejar ningún grupo muscular con un único ejercicio suelto.
void main() {
  // ----------------------------------------------------------
  //  Catálogo de prueba
  // ----------------------------------------------------------
  GymExercise ej(
    String id,
    String nombre,
    List<String> musculos,
    List<String> equipo,
    String patron,
    String tipo, {
    String dificultad = 'principiante',
    String entorno = 'gimnasio',
    int prioridad = 1,
  }) {
    return GymExercise(
      id: id,
      name: nombre,
      categoryId: 'gym',
      description: '',
      dificultad: dificultad,
      equipamiento: equipo,
      instrucciones: '',
      musculos: musculos,
      patron: patron,
      tipo: tipo,
      entorno: entorno,
      prioridad: prioridad,
    );
  }

  /// Cinco ejercicios por cada grupo grande, mezclando compuestos
  /// y aislamiento, para que el generador tenga de dónde elegir.
  List<GymExercise> catalogo() {
    final lista = <GymExercise>[];
    final grupos = {
      'pecho': ['empuje_horizontal', 'aislamiento_pecho'],
      'espalda_dorsal': ['tiron_horizontal', 'tiron_vertical'],
      'hombros': ['empuje_vertical', 'hombro_lateral'],
      'cuadriceps': ['rodilla', 'cuadriceps'],
      'isquiotibiales': ['cadera', 'isquios'],
      'glúteos': ['cadera', 'gluteo'],
      'biceps': ['biceps', 'biceps'],
      'triceps': ['empuje_vertical', 'triceps'],
      'trapecio': ['trapecio', 'trapecio'],
      'pantorrillas': ['gemelo', 'gemelo'],
      'core': ['core', 'core'],
      'oblicuos': ['oblicuo', 'oblicuo'],
      'antebrazo': ['antebrazo', 'antebrazo'],
      'espalda_baja': ['lumbar', 'lumbar'],
    };

    grupos.forEach((musculo, patrones) {
      for (var i = 0; i < 5; i++) {
        final compuesto = i < 2;
        lista.add(ej(
          '${musculo}_$i',
          '$musculo ejercicio $i',
          [musculo],
          const ['mancuernas'],
          compuesto ? patrones[0] : '${patrones[1]}_$i',
          compuesto ? 'compuesto' : 'aislamiento',
        ));
      }
    });
    return lista;
  }

  GymProfile perfil({
    int dias = 4,
    List<String> equipo = const ['Gimnasio'],
    String nivel = 'principiante',
    String objetivo = 'ganar musculo',
    List<String> musculos = const ['Cuerpo completo'],
  }) {
    return GymProfile(
      uid: 'u1',
      days: dias,
      equipamiento: equipo,
      level: nivel,
      objetivo: objetivo,
      musculos: musculos,
      createdAt: DateTime(2026, 8, 26),
    );
  }

  // ----------------------------------------------------------
  group('Generador de rutinas', () {
    test('crea tantos días como pidió el usuario', () {
      for (final dias in [3, 4, 5, 6, 7]) {
        final plan =
            GymService.generatePlan('u1', perfil(dias: dias), catalogo());
        expect(plan.days.length, dias, reason: 'con $dias días');
      }
    });

    test('ningún ejercicio se repite dentro de la misma sesión', () {
      final plan = GymService.generatePlan('u1', perfil(dias: 5), catalogo());
      for (final dia in plan.days) {
        final ids = dia.exercises.map((e) => e.exerciseId).toList();
        expect(ids.length, ids.toSet().length,
            reason: 'repetido en ${dia.name}: $ids');
      }
    });

    test('ningún día se queda vacío', () {
      final plan = GymService.generatePlan('u1', perfil(dias: 4), catalogo());
      for (final dia in plan.days) {
        expect(dia.exercises, isNotEmpty, reason: dia.name);
      }
    });

    test('los compuestos van antes que el aislamiento en cada músculo', () {
      final cat = catalogo();
      final porId = {for (final e in cat) e.id: e};
      final plan = GymService.generatePlan('u1', perfil(dias: 5), cat);

      for (final dia in plan.days) {
        final porMusculo = <String, List<bool>>{};
        for (final e in dia.exercises) {
          final compuesto = porId[e.exerciseId]?.esCompuesto ?? false;
          porMusculo.putIfAbsent(e.musculo, () => []).add(compuesto);
        }
        porMusculo.forEach((musculo, tipos) {
          var vistoAislamiento = false;
          for (final esCompuesto in tipos) {
            if (!esCompuesto) vistoAislamiento = true;
            expect(!(esCompuesto && vistoAislamiento), isTrue,
                reason: 'en ${dia.name}, $musculo: $tipos');
          }
        });
      }
    });

    test('un grupo muscular nunca lleva más de dos compuestos', () {
      final cat = catalogo();
      final porId = {for (final e in cat) e.id: e};
      final plan = GymService.generatePlan('u1', perfil(dias: 5), cat);

      for (final dia in plan.days) {
        final compuestosPorMusculo = <String, int>{};
        for (final e in dia.exercises) {
          if (porId[e.exerciseId]?.esCompuesto ?? false) {
            compuestosPorMusculo[e.musculo] =
                (compuestosPorMusculo[e.musculo] ?? 0) + 1;
          }
        }
        compuestosPorMusculo.forEach((m, n) {
          expect(n, lessThanOrEqualTo(2), reason: '${dia.name} · $m');
        });
      }
    });

    test('todas las series y repeticiones son positivas', () {
      final plan = GymService.generatePlan('u1', perfil(dias: 4), catalogo());
      for (final dia in plan.days) {
        for (final e in dia.exercises) {
          expect(e.series, greaterThan(0));
          expect(e.reps, greaterThan(0));
        }
      }
    });

    test('cada ejercicio queda asignado a un grupo muscular', () {
      final plan = GymService.generatePlan('u1', perfil(dias: 4), catalogo());
      for (final dia in plan.days) {
        for (final e in dia.exercises) {
          expect(e.musculo, isNotEmpty);
          expect(e.musculo, isNot('general'));
        }
      }
    });

    test('el objetivo de fuerza da menos repeticiones que la hipertrofia',
        () {
      final cat = catalogo();
      final fuerza = GymService.generatePlan(
          'u1', perfil(objetivo: 'fuerza', nivel: 'avanzado'), cat);
      final hipertrofia = GymService.generatePlan(
          'u1', perfil(objetivo: 'ganar musculo', nivel: 'avanzado'), cat);

      double media(GymPlan plan) {
        final ejercicios =
            plan.days.expand<GymPlanExercise>((d) => d.exercises).toList();
        if (ejercicios.isEmpty) return 0;
        final total = ejercicios.fold<int>(0, (a, e) => a + e.reps);
        return total / ejercicios.length;
      }

      expect(media(fuerza), lessThan(media(hipertrofia)));
    });

    test('no aparece ningún ejercicio que necesite material no disponible',
        () {
      final cat = [
        ...catalogo(),
        ej('maquina_1', 'Solo máquina', ['pecho'], const ['maquina_pecho'],
            'empuje_horizontal', 'compuesto'),
      ];
      final porId = {for (final e in cat) e.id: e};

      final plan = GymService.generatePlan(
          'u1', perfil(equipo: const ['Mancuernas']), cat);

      final permitidos =
          GymService.expandirEquipamiento(const ['Mancuernas']);
      for (final dia in plan.days) {
        for (final e in dia.exercises) {
          final ejercicio = porId[e.exerciseId]!;
          for (final material in ejercicio.equipamiento) {
            expect(permitidos.contains(GymService.norm(material)), isTrue,
                reason: '${ejercicio.name} necesita $material');
          }
        }
      }
    });

    test('con gimnasio se evitan los ejercicios de peso corporal', () {
      final cat = [
        ...catalogo(),
        ej('flexiones', 'Flexiones', ['pecho'], const [],
            'empuje_horizontal', 'compuesto', entorno: 'casa'),
      ];
      final plan =
          GymService.generatePlan('u1', perfil(equipo: const ['Gimnasio']), cat);

      final ids = plan.days.expand((d) => d.exercises).map((e) => e.exerciseId);
      expect(ids.contains('flexiones'), isFalse);
    });

    test('el énfasis muscular añade volumen a esos grupos', () {
      final cat = catalogo();
      final normal = GymService.generatePlan('u1', perfil(dias: 5), cat);
      final brazos = GymService.generatePlan(
          'u1', perfil(dias: 5, musculos: const ['Brazos']), cat);

      int cuenta(GymPlan plan, List<String> grupos) => plan.days
          .expand<GymPlanExercise>((d) => d.exercises)
          .where((e) => grupos.contains(e.musculo))
          .length;

      const brazosIds = ['biceps', 'triceps', 'antebrazo', 'hombros'];
      expect(cuenta(brazos, brazosIds),
          greaterThanOrEqualTo(cuenta(normal, brazosIds)));
    });
  });

  // ----------------------------------------------------------
  group('Sustitución de ejercicios', () {
    test('propone alternativas del mismo músculo', () {
      final cat = catalogo();
      final actual = cat.firstWhere((e) => e.id == 'pecho_0');

      final alts = GymService.alternativas(
        actual: actual,
        catalogo: cat,
        equipamientoUsuario: const ['Gimnasio'],
        yaEnLaSesion: {'pecho_0'},
      );

      expect(alts, isNotEmpty);
      for (final a in alts) {
        expect(a.musculoPrincipal, 'pecho');
        expect(a.id, isNot('pecho_0'));
      }
    });

    test('no propone ejercicios que ya están en la sesión', () {
      final cat = catalogo();
      final actual = cat.firstWhere((e) => e.id == 'pecho_0');

      final alts = GymService.alternativas(
        actual: actual,
        catalogo: cat,
        equipamientoUsuario: const ['Gimnasio'],
        yaEnLaSesion: {'pecho_0', 'pecho_1', 'pecho_2'},
      );

      for (final a in alts) {
        expect(['pecho_0', 'pecho_1', 'pecho_2'].contains(a.id), isFalse);
      }
    });

    test('devuelve como mucho el número pedido', () {
      final cat = catalogo();
      final alts = GymService.alternativas(
        actual: cat.first,
        catalogo: cat,
        equipamientoUsuario: const ['Gimnasio'],
        yaEnLaSesion: {},
        cuantos: 2,
      );
      expect(alts.length, lessThanOrEqualTo(2));
    });

    test('respeta el material del usuario', () {
      final cat = [
        ...catalogo(),
        ej('solo_polea', 'Cruces en polea', ['pecho'], const ['polea'],
            'aislamiento_pecho', 'aislamiento'),
      ];
      final actual = cat.firstWhere((e) => e.id == 'pecho_0');

      final alts = GymService.alternativas(
        actual: actual,
        catalogo: cat,
        equipamientoUsuario: const ['Mancuernas'],
        yaEnLaSesion: {'pecho_0'},
        cuantos: 5,
      );

      expect(alts.any((a) => a.id == 'solo_polea'), isFalse);
    });
  });

  // ----------------------------------------------------------
  group('Normalización de texto', () {
    test('quita acentos y pasa a minúsculas', () {
      expect(GymService.norm('Glúteos'), 'gluteos');
      expect(GymService.norm('TRÍCEPS'), 'triceps');
      expect(GymService.norm('  Máquinas '), 'maquinas');
    });
  });
}
