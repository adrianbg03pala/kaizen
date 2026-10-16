import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/gym_profile.dart';
import '../data/plantillas_rutina.dart';
import 'package:flutter/foundation.dart';

/// Motor de rutinas de KAIZEN.
///
/// Programa como lo haría un entrenador: reparte volumen semanal por grupo
/// muscular, nunca deja un músculo con un solo ejercicio suelto, pone los
/// compuestos antes que el aislamiento y respeta el material disponible.
class GymService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final Random _rnd = Random();

  // ==========================================================
  //  DICCIONARIOS
  // ==========================================================

  static const List<String> _todoElMaterial = [
    'mancuerna', 'mancuernas',
    'barra', 'barra_hex', 'barra_t', 'barra_dominadas', 'disco_pesa',
    'banco', 'banco_inclinado', 'banco_declinado', 'banco_predicador',
    'paralelas',
    'maquina_abdominales', 'maquina_abductores', 'maquina_aductores',
    'maquina_aperturas', 'maquina_curl', 'maquina_dips', 'maquina_espalda',
    'maquina_extension', 'maquina_flexion', 'maquina_hombros',
    'maquina_isquios', 'maquina_jalon', 'maquina_lateral',
    'maquina_pantorrillas', 'maquina_pecho', 'maquina_prensa',
    'maquina_prensa_45', 'maquina_press', 'maquina_remo',
    'maquina_reverse_pec', 'maquina_smith', 'maquina_triceps',
    'polea', 'poleas', 'cuerda',
  ];

  /// Opción del cuestionario -> tokens reales de Firestore
  static final Map<String, List<String>> equipamientoMap = {
    // Preset: acceso a un gimnasio completo
    'gimnasio': _todoElMaterial,
    'mancuernas': const ['mancuerna', 'mancuernas'],
    'barra': const ['barra', 'barra_hex', 'barra_t', 'barra_dominadas', 'disco_pesa'],
    'banco': const [
      'banco', 'banco_inclinado', 'banco_declinado', 'banco_predicador'
    ],
    'maquinas': const [
      'maquina_abdominales', 'maquina_abductores', 'maquina_aductores',
      'maquina_aperturas', 'maquina_curl', 'maquina_dips', 'maquina_espalda',
      'maquina_extension', 'maquina_flexion', 'maquina_hombros',
      'maquina_isquios', 'maquina_jalon', 'maquina_lateral',
      'maquina_pantorrillas', 'maquina_pecho', 'maquina_prensa',
      'maquina_prensa_45', 'maquina_press', 'maquina_remo',
      'maquina_reverse_pec', 'maquina_smith', 'maquina_triceps',
      'polea', 'poleas', 'cuerda',
    ],
    'peso corporal': const ['barra_dominadas', 'paralelas'],
  };

  /// Opción del cuestionario -> músculos a enfatizar
  static const Map<String, List<String>> musculosMap = {
    'cuerpo completo': [],
    'brazos': ['biceps', 'triceps', 'antebrazo', 'hombros'],
    'espalda + pecho': ['pecho', 'espalda_dorsal', 'trapecio'],
    'piernas': ['cuadriceps', 'isquiotibiales', 'glúteos', 'pantorrillas'],
    'core': ['core', 'oblicuos'],
  };

  static String norm(String s) {
    var t = s.toLowerCase().trim();
    const from = 'áàäâéèëêíìïîóòöôúùüûñç';
    const to = 'aaaaeeeeiiiioooouuuunc';
    for (var i = 0; i < from.length; i++) {
      t = t.replaceAll(from[i], to[i]);
    }
    return t;
  }

  // ==========================================================
  //  FIRESTORE
  // ==========================================================

  static Future<void> saveGymProfile(String uid, GymProfile profile) async {
    await _firestore
        .collection('users')
        .doc(uid)
        .collection('gym_profile')
        .doc('profile')
        .set(profile.toFirestore());
  }

  static Future<GymProfile?> getGymProfile(String uid) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(uid)
          .collection('gym_profile')
          .doc('profile')
          .get();
      if (doc.exists) return GymProfile.fromFirestore(doc.data()!, uid);
    } catch (e) {
      debugPrint('Error obteniendo perfil gym: $e');
    }
    return null;
  }

  /// Catálogo de ejercicios ya leído en esta sesión.
  ///
  /// La colección es común, de solo lectura y no cambia: las reglas de
  /// seguridad impiden que la aplicación la modifique. Sin esta caché,
  /// cada visita a Inicio o al plan costaba 141 lecturas de Firestore,
  /// que es gasto puro contra la cuota descrita en la restricción RES-06.
  static List<GymExercise>? _catalogo;

  /// Descarta el catálogo en memoria. Solo hace falta si se actualiza la
  /// colección desde fuera de la aplicación y se quiere releer sin
  /// reiniciarla.
  static void limpiarCatalogo() => _catalogo = null;

  static Future<List<GymExercise>> getAllExercises() async {
    final enMemoria = _catalogo;
    if (enMemoria != null) return enMemoria;

    try {
      final snapshot = await _firestore.collection('ejercicios').get();
      final list = snapshot.docs
          .map((doc) => GymExercise.fromFirestore({...doc.data(), 'id': doc.id}))
          .toList();
      // Una lista vacía no se guarda: significa que la lectura falló o que
      // el catálogo aún no se ha cargado, y cachearla dejaría la aplicación
      // sin ejercicios hasta reiniciarla.
      if (list.isNotEmpty) _catalogo = list;
      return list;
    } catch (e) {
      debugPrint('Error obteniendo ejercicios: $e');
      return [];
    }
  }

  static Future<void> savePlan(String uid, GymPlan plan) async {
    await _firestore
        .collection('users')
        .doc(uid)
        .collection('gym_plans')
        .doc(plan.planId)
        .set(plan.toFirestore());
  }

  static Future<List<GymPlan>> getUserPlans(String uid) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(uid)
          .collection('gym_plans')
          .get();
      final plans = snapshot.docs
          .map((doc) => GymPlan.fromFirestore(doc.data(), doc.id, uid))
          .toList();
      plans.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return plans;
    } catch (e) {
      debugPrint('Error obteniendo planes: $e');
      return [];
    }
  }

  static Future<void> completeDay({
    required String uid,
    required GymPlan plan,
    required String dayId,
    required int ejerciciosHechos,
    required int segundos,
  }) async {
    final now = DateTime.now();
    for (final d in plan.days) {
      if (d.dayId == dayId) {
        d.completed = true;
        d.completedAt = now;
      }
    }
    await savePlan(uid, plan);

    final day = plan.days.firstWhere((d) => d.dayId == dayId);
    await _firestore.collection('users').doc(uid).collection('gym_history').add({
      'planId': plan.planId,
      'dayId': dayId,
      'dayName': day.name,
      'exercises': ejerciciosHechos,
      'seconds': segundos,
      'completedAt': now.toIso8601String(),
    });
  }

  static Future<List<GymHistoryEntry>> getHistory(String uid) async {
    try {
      final snap = await _firestore
          .collection('users')
          .doc(uid)
          .collection('gym_history')
          .get();
      final list = snap.docs
          .map((d) => GymHistoryEntry.fromFirestore(d.data(), d.id))
          .toList();
      list.sort((a, b) => b.completedAt.compareTo(a.completedAt));
      return list;
    } catch (e) {
      debugPrint('Error obteniendo histórico gym: $e');
      return [];
    }
  }

  static Future<void> resetPlanCycle(String uid, GymPlan plan) async {
    for (final d in plan.days) {
      d.completed = false;
      d.completedAt = null;
    }
    await savePlan(uid, plan);
  }

  static Future<void> deleteAllGymData(String uid) async {
    try {
      for (final c in ['gym_plans', 'gym_history']) {
        final snap =
            await _firestore.collection('users').doc(uid).collection(c).get();
        for (final doc in snap.docs) {
          await doc.reference.delete();
        }
      }
      await _firestore
          .collection('users')
          .doc(uid)
          .collection('gym_profile')
          .doc('profile')
          .delete();
    } catch (e) {
      debugPrint('Error borrando datos de gym: $e');
    }
  }

  // ==========================================================
  //  MATERIAL DISPONIBLE
  // ==========================================================

  static Set<String> expandirEquipamiento(List<String> seleccion) {
    final tokens = <String>{};
    for (final op in seleccion) {
      final key = norm(op);
      for (final e in equipamientoMap.entries) {
        if (key == e.key || key.contains(e.key) || e.key.contains(key)) {
          tokens.addAll(e.value);
          break;
        }
      }
    }
    return tokens;
  }

  static Set<String> _expandirMusculos(List<String> seleccion) {
    final tokens = <String>{};
    for (final op in seleccion) {
      final key = norm(op);
      if (key.contains('completo')) return {};
      for (final e in musculosMap.entries) {
        if (key == e.key || key.contains(e.key) || e.key.contains(key)) {
          tokens.addAll(e.value);
          break;
        }
      }
    }
    return tokens;
  }

  /// ¿El usuario tiene acceso a un gimnasio de verdad?
  static bool tieneGimnasio(List<String> equipamiento) {
    final n = equipamiento.map(norm).toList();
    return n.any((e) => e.contains('gimnasio') || e.contains('maquina'));
  }

  /// ¿Puede hacer este ejercicio con lo que tiene?
  static bool _puedeHacerlo(GymExercise ej, Set<String> material) {
    if (ej.equipamiento.isEmpty) return true; // peso corporal
    return ej.equipamiento.map(norm).every(material.contains);
  }

  static bool _nivelOk(GymExercise ej, int maxNivel) {
    const orden = ['principiante', 'intermedio', 'avanzado'];
    final n = orden.indexOf(norm(ej.dificultad));
    return n == -1 || n <= maxNivel;
  }

  // ==========================================================
  //  GENERACIÓN DEL PLAN
  // ==========================================================

  static GymPlan generatePlan(
    String uid,
    GymProfile profile,
    List<GymExercise> catalogo,
  ) {
    final material = expandirEquipamiento(profile.equipamiento);
    final enfasis = _expandirMusculos(profile.musculos);
    final enGimnasio = tieneGimnasio(profile.equipamiento);

    const orden = ['principiante', 'intermedio', 'avanzado'];
    var maxNivel = orden.indexOf(norm(profile.level));
    if (maxNivel == -1) maxNivel = 0;

    // Ejercicios que realmente puede hacer
    var disponibles = catalogo
        .where((e) => _puedeHacerlo(e, material) && _nivelOk(e, maxNivel))
        .toList();

    // Red de seguridad escalonada: primero subimos un escalón de nivel,
    // y solo si aun así no llega, ignoramos el material.
    if (disponibles.length < 20 && maxNivel < 2) {
      disponibles = catalogo
          .where((e) => _puedeHacerlo(e, material) && _nivelOk(e, maxNivel + 1))
          .toList();
    }
    if (disponibles.length < 20) {
      disponibles = catalogo.where((e) => _puedeHacerlo(e, material)).toList();
    }
    if (disponibles.length < 12) {
      disponibles = List.of(catalogo);
    }


    final dias = _construirDias(
      numDias: profile.days,
      disponibles: disponibles,
      enfasis: enfasis,
      enGimnasio: enGimnasio,
      nivel: norm(profile.level),
      objetivo: norm(profile.objetivo),
    );

    return GymPlan(
      planId: 'gym_plan_${DateTime.now().millisecondsSinceEpoch}',
      uid: uid,
      name: 'Rutina de ${profile.days} días',
      days: dias,
      createdAt: DateTime.now(),
    );
  }


  /// ¿Hay ejercicios suficientes por grupo muscular para una rutina dividida?
  /// Si no, se programa cuerpo completo.
  static bool _admiteRutinaDividida(List<GymExercise> disponibles) {
    const grandes = ['pecho', 'espalda_dorsal', 'hombros', 'cuadriceps'];
    for (final m in grandes) {
      final n = disponibles
          .where((e) => norm(e.musculoPrincipal) == norm(m))
          .length;
      if (n < 4) return false;
    }
    return true;
  }

  static List<GymDay> _construirDias({
    required int numDias,
    required List<GymExercise> disponibles,
    required Set<String> enfasis,
    required bool enGimnasio,
    required String nivel,
    required String objetivo,
  }) {
    final plantilla = _admiteRutinaDividida(disponibles)
        ? plantillaDividida(numDias)
        : plantillaCuerpoCompleto(numDias);
    final dias = <GymDay>[];

    // Evita repetir el mismo ejercicio en toda la semana mientras se pueda
    final usadosSemana = <String>{};

    for (var i = 0; i < plantilla.length; i++) {
      final def = plantilla[i];
      final ejerciciosDia = <GymPlanExercise>[];
      final patronesDia = <String>{};
      final usadosDia = <String>{};

      // Ordena los bloques como los entrenaría un profesional
      final bloques = List<Bloque>.from(def.bloques)
        ..sort((a, b) =>
            Musculos.posicion(a.musculo).compareTo(Musculos.posicion(b.musculo)));

      for (final bloque in bloques) {
        // El énfasis del usuario suma un ejercicio extra a ese músculo
        var cantidad = bloque.cantidad;
        if (enfasis.contains(bloque.musculo) && cantidad < 5) cantidad++;

        final elegidos = _elegirParaMusculo(
          musculo: bloque.musculo,
          cantidad: cantidad,
          disponibles: disponibles,
          usadosSemana: usadosSemana,
          usadosDia: usadosDia,
          patronesDia: patronesDia,
          enGimnasio: enGimnasio,
          nivel: nivel,
        );

        for (final ej in elegidos) {
          usadosSemana.add(ej.id);
          usadosDia.add(ej.id);
          patronesDia.add(ej.patron);
          final sr = _seriesYReps(ej, nivel, objetivo);
          ejerciciosDia.add(GymPlanExercise(
            exerciseId: ej.id,
            series: sr.$1,
            reps: sr.$2,
            musculo: bloque.musculo,
          ));
        }
      }

      dias.add(GymDay(
        dayId: 'day_${i + 1}',
        name: 'Día ${i + 1} · ${def.nombre}',
        exercises: ejerciciosDia,
      ));
    }

    return dias;
  }

  /// Elige N ejercicios para un músculo: compuestos primero, variedad de
  /// patrones, y penalizando el peso corporal si tiene gimnasio.
  static List<GymExercise> _elegirParaMusculo({
    required String musculo,
    required int cantidad,
    required List<GymExercise> disponibles,
    required Set<String> usadosSemana,
    required Set<String> usadosDia,
    required Set<String> patronesDia,
    required bool enGimnasio,
    required String nivel,
  }) {
    // Nunca el mismo ejercicio dos veces en la misma sesión
    disponibles = disponibles.where((e) => !usadosDia.contains(e.id)).toList();

    // 1) Los que trabajan ese músculo como principal
    var candidatos =
        disponibles.where((e) => norm(e.musculoPrincipal) == norm(musculo)).toList();

    // 2) Si no llegan, admitimos los que lo trabajan como secundario
    if (candidatos.length < cantidad) {
      final extra = disponibles.where((e) =>
          norm(e.musculoPrincipal) != norm(musculo) &&
          e.musculos.map(norm).contains(norm(musculo)));
      candidatos = [...candidatos, ...extra];
    }
    if (candidatos.length < cantidad) {
      final extra = disponibles.where((e) =>
          !candidatos.contains(e) &&
          e.musculosSecundarios.map(norm).contains(norm(musculo)));
      candidatos = [...candidatos, ...extra];
    }

    if (candidatos.isEmpty) return [];

    // ---- Composición del bloque, como la haría un entrenador ----
    // Nadie manda cuatro press de banca seguidos: se empieza con
    // uno o dos compuestos pesados y se termina con aislamiento.
    final maxCompuestos = switch (cantidad) {
      <= 1 => 1,
      2 => 1,
      _ => 2,
    };

    final seleccion = <GymExercise>[];
    final patrones = Set<String>.from(patronesDia);
    var compuestosPuestos = 0;

    for (var i = 0; i < cantidad; i++) {
      // ¿Toca compuesto o aislamiento en esta posición?
      final tocaCompuesto = compuestosPuestos < maxCompuestos;

      GymExercise? mejor;
      var mejorNota = -1e9;

      for (final ej in candidatos) {
        if (seleccion.contains(ej)) continue;

        var nota = 0.0;

        // Lo que toca según la composición manda por encima de todo
        if (tocaCompuesto) {
          nota += ej.esCompuesto ? 40 : 0;
        } else {
          nota += ej.esCompuesto ? 0 : 40;
        }

        // Prioridad del catálogo: 1 principal, 3 accesorio
        nota += (4 - ej.prioridad) * 6;

        // En un gimnasio no se hacen flexiones si hay banco y mancuernas
        if (enGimnasio && ej.esPesoCorporal) nota -= 25;
        if (!enGimnasio && ej.entorno == 'casa') nota += 8;
        if (enGimnasio && ej.entorno == 'gimnasio') nota += 6;

        // Variedad de movimientos: nada de tres presses seguidos
        if (patrones.contains(ej.patron)) nota -= 45;

        // Que no se repita en toda la semana
        if (usadosSemana.contains(ej.id)) nota -= 30;

        // Nivel exacto suma un poco
        if (norm(ej.dificultad) == nivel) nota += 4;

        // Desempate aleatorio para que dos rutinas no salgan idénticas
        nota += _rnd.nextDouble() * 4;

        if (nota > mejorNota) {
          mejorNota = nota;
          mejor = ej;
        }
      }

      if (mejor == null) break;
      seleccion.add(mejor);
      patrones.add(mejor.patron);
      if (mejor.esCompuesto) compuestosPuestos++;
    }

    // Dentro del músculo: compuestos delante, aislamiento detrás
    seleccion.sort((a, b) {
      if (a.esCompuesto != b.esCompuesto) return a.esCompuesto ? -1 : 1;
      return a.prioridad.compareTo(b.prioridad);
    });

    return seleccion;
  }

  /// Series y repeticiones según nivel, objetivo y tipo de ejercicio.
  /// Los compuestos llevan más series y menos repeticiones.
  static (int, int) _seriesYReps(
      GymExercise ej, String nivel, String objetivo) {
    int series;
    int reps;

    if (objetivo.contains('fuerza')) {
      series = ej.esCompuesto ? 5 : 3;
      reps = ej.esCompuesto ? 5 : 10;
    } else if (objetivo.contains('definicion')) {
      series = 3;
      reps = ej.esCompuesto ? 12 : 15;
    } else if (objetivo.contains('resistencia')) {
      series = 3;
      reps = ej.esCompuesto ? 15 : 20;
    } else {
      // hipertrofia
      series = ej.esCompuesto ? 4 : 3;
      reps = ej.esCompuesto ? 8 : 12;
    }

    if (nivel == 'principiante') {
      series = (series - 1).clamp(2, 5);
      reps = (reps + 2).clamp(5, 25);
    } else if (nivel == 'avanzado' && ej.esCompuesto) {
      series = (series + 1).clamp(2, 6);
    }

    // Los isométricos se miden en segundos
    if (ej.patron == 'core' && ej.repBase >= 30) {
      reps = ej.repBase;
    }

    return (series, reps);
  }

  // ==========================================================
  //  SUSTITUIR UN EJERCICIO
  // ==========================================================

  /// Devuelve hasta [cuantos] alternativas para [actual]: mismo músculo,
  /// preferiblemente mismo patrón, con el material que tiene el usuario
  /// y sin repetir lo que ya hay en la sesión.
  static List<GymExercise> alternativas({
    required GymExercise actual,
    required List<GymExercise> catalogo,
    required List<String> equipamientoUsuario,
    required Set<String> yaEnLaSesion,
    int cuantos = 2,
  }) {
    final material = expandirEquipamiento(equipamientoUsuario);
    final enGimnasio = tieneGimnasio(equipamientoUsuario);

    final candidatos = catalogo.where((e) {
      if (e.id == actual.id) return false;
      if (yaEnLaSesion.contains(e.id)) return false;
      if (!_puedeHacerlo(e, material)) return false;
      // Tiene que trabajar el mismo músculo principal
      return norm(e.musculoPrincipal) == norm(actual.musculoPrincipal) ||
          e.musculos.map(norm).contains(norm(actual.musculoPrincipal));
    }).toList();

    candidatos.sort((a, b) {
      double nota(GymExercise e) {
        var n = 0.0;
        if (e.patron == actual.patron) n += 20; // mismo movimiento
        if (e.tipo == actual.tipo) n += 10; // compuesto por compuesto
        if (norm(e.musculoPrincipal) == norm(actual.musculoPrincipal)) n += 8;
        if (norm(e.dificultad) == norm(actual.dificultad)) n += 4;
        if (enGimnasio && e.esPesoCorporal) n -= 15;
        n += (4 - e.prioridad) * 2;
        return n;
      }

      return nota(b).compareTo(nota(a));
    });

    return candidatos.take(cuantos).toList();
  }
}
