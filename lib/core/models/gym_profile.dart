class GymProfile {
  final String uid;
  final int days;
  final List<String> equipamiento;
  final String level; // principiante, intermedio, avanzado
  final String objetivo; // ganar_musculo, fuerza, definicion, resistencia
  final List<String> musculos;
  final DateTime createdAt;

  GymProfile({
    required this.uid,
    required this.days,
    required this.equipamiento,
    required this.level,
    required this.objetivo,
    required this.musculos,
    required this.createdAt,
  });

  factory GymProfile.fromFirestore(Map<String, dynamic> data, String uid) {
    return GymProfile(
      uid: uid,
      days: data['days'] ?? 3,
      equipamiento: List<String>.from(data['equipamiento'] ?? []),
      level: data['level'] ?? 'principiante',
      objetivo: data['objetivo'] ?? 'ganar_musculo',
      musculos: List<String>.from(data['musculos'] ?? []),
      createdAt: data['createdAt'] != null
          ? DateTime.parse(data['createdAt'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'days': days,
      'equipamiento': equipamiento,
      'level': level,
      'objetivo': objetivo,
      'musculos': musculos,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

class GymExercise {
  final String id;
  final String name;
  final String categoryId;
  final String description;
  final String dificultad;
  final List<String> equipamiento;
  final String instrucciones;
  final List<String> musculos;
  final List<String> musculosSecundarios;
  final int repBase;
  final int seriesBase;

  /// Patrón de movimiento: empuje_horizontal, tiron_vertical, rodilla,
  /// cadera, biceps, core… Sirve para ordenar la sesión y buscar sustitutos.
  final String patron;

  /// compuesto | aislamiento. Los compuestos van primero.
  final String tipo;

  /// gimnasio | casa | ambos
  final String entorno;

  /// 1 principal · 2 secundario · 3 accesorio
  final int prioridad;

  GymExercise({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.description,
    required this.dificultad,
    required this.equipamiento,
    required this.instrucciones,
    required this.musculos,
    this.musculosSecundarios = const [],
    this.repBase = 10,
    this.seriesBase = 3,
    this.patron = 'otro',
    this.tipo = 'aislamiento',
    this.entorno = 'ambos',
    this.prioridad = 2,
  });

  bool get esCompuesto => tipo == 'compuesto';
  bool get esPesoCorporal => equipamiento.isEmpty;

  /// Músculo principal, para agrupar la sesión
  String get musculoPrincipal =>
      musculos.isEmpty ? 'general' : musculos.first;

  /// Texto legible del equipamiento -> "barra, banco"
  /// Material del ejercicio, escrito para leerse.
  ///
  /// El catalogo guarda identificadores en minuscula, sin tildes y con guion
  /// bajo, como `maquina_press` o `barra_hex`, porque es lo que se compara
  /// contra lo que el usuario declara tener. Eso vale para el filtro, pero no
  /// para enseñarlo en pantalla. Aqui se traduce cada identificador a su
  /// familia, y se eliminan los repetidos: un ejercicio que use
  /// `maquina_press` y `maquina_pecho` dice «Máquina» una sola vez.
  String get equipamientoText {
    if (equipamiento.isEmpty) return 'Peso corporal';

    const familias = <String, String>{
      'maquina': 'Máquina',
      'mancuerna': 'Mancuernas',
      'barra': 'Barra',
      'banco': 'Banco',
      'polea': 'Polea',
      'poleas': 'Polea',
      'cuerda': 'Polea',
      'disco': 'Disco',
      'kettlebell': 'Kettlebell',
      'goma': 'Goma elástica',
      'paralelas': 'Paralelas',
      'esterilla': 'Esterilla',
      'step': 'Step',
      'rueda': 'Rueda abdominal',
    };

    final nombres = <String>{};
    for (final token in equipamiento) {
      final t = token.toLowerCase();
      final familia = familias.entries
          .firstWhere((e) => t.startsWith(e.key),
              orElse: () => const MapEntry('', ''))
          .value;
      nombres.add(familia.isNotEmpty
          ? familia
          : t.replaceAll('_', ' ').replaceFirstMapped(
              RegExp('^.'), (m) => m[0]!.toUpperCase()));
    }
    return nombres.join(' · ');
  }

  /// Acepta tanto String como List en el campo equipamiento
  static List<String> _asList(dynamic value) {
    if (value == null) return const [];
    if (value is List) return value.map((e) => e.toString()).toList();
    if (value is String && value.trim().isNotEmpty) return [value];
    return const [];
  }

  factory GymExercise.fromFirestore(Map<String, dynamic> data) {
    return GymExercise(
      // Los documentos de Firestore usan nombres en español
      id: (data['id'] ?? '').toString(),
      name: (data['nombre'] ?? data['name'] ?? data['id'] ?? 'Ejercicio')
          .toString(),
      categoryId:
          (data['categoriaId'] ?? data['categoryId'] ?? 'gym').toString(),
      description:
          (data['descripcion'] ?? data['description'] ?? '').toString(),
      dificultad: (data['dificultad'] ?? 'principiante').toString(),
      equipamiento: _asList(data['equipamiento']),
      instrucciones: (data['instrucciones'] ?? '').toString(),
      musculos: _asList(data['musculos']),
      musculosSecundarios: _asList(data['musculosSecundarios']),
      repBase: (data['repBase'] as num?)?.toInt() ?? 10,
      seriesBase: (data['seriesBase'] as num?)?.toInt() ?? 3,
      patron: (data['patron'] ?? 'otro').toString(),
      tipo: (data['tipo'] ?? 'aislamiento').toString(),
      entorno: (data['entorno'] ?? 'ambos').toString(),
      prioridad: (data['prioridad'] as num?)?.toInt() ?? 2,
    );
  }
}

/// Nombres legibles de los grupos musculares
class Musculos {
  static const Map<String, String> nombres = {
    'pecho': 'Pecho',
    'espalda_dorsal': 'Espalda',
    'espalda_baja': 'Lumbares',
    'hombros': 'Hombros',
    'trapecio': 'Trapecio',
    'biceps': 'Bíceps',
    'triceps': 'Tríceps',
    'antebrazo': 'Antebrazo',
    'cuadriceps': 'Cuádriceps',
    'isquiotibiales': 'Femoral',
    'glúteos': 'Glúteos',
    'gluteos': 'Glúteos',
    'aductores': 'Aductores',
    'abductores': 'Abductores',
    'pantorrillas': 'Gemelos',
    'core': 'Abdomen',
    'oblicuos': 'Oblicuos',
  };

  static String nombre(String id) => nombres[id] ?? id;

  /// Orden en que se entrenan dentro de una sesión:
  /// grandes primero, pequeños al final.
  static const List<String> orden = [
    'cuadriceps',
    'glúteos',
    'isquiotibiales',
    'espalda_dorsal',
    'pecho',
    'hombros',
    'trapecio',
    'espalda_baja',
    'biceps',
    'triceps',
    'antebrazo',
    'pantorrillas',
    'aductores',
    'abductores',
    'core',
    'oblicuos',
  ];

  static int posicion(String id) {
    final i = orden.indexOf(id);
    return i == -1 ? 99 : i;
  }
}

class GymPlanExercise {
  /// Se puede cambiar por un sustituto, por eso no es final
  String exerciseId;
  int series;
  int reps;

  /// Grupo muscular al que pertenece dentro de la sesión.
  /// Permite agrupar la vista sin depender del catálogo.
  String musculo;

  bool completed;

  GymPlanExercise({
    required this.exerciseId,
    required this.series,
    required this.reps,
    this.musculo = 'general',
    this.completed = false,
  });

  factory GymPlanExercise.fromJson(Map<String, dynamic> json) {
    return GymPlanExercise(
      exerciseId: json['exerciseId'] ?? '',
      series: json['series'] ?? 3,
      reps: json['reps'] ?? 10,
      musculo: (json['musculo'] ?? 'general').toString(),
      completed: json['completed'] ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'exerciseId': exerciseId,
        'series': series,
        'reps': reps,
        'musculo': musculo,
        'completed': completed,
      };
}

class GymDay {
  final String dayId;
  final String name;
  final List<GymPlanExercise> exercises;
  bool completed;
  DateTime? completedAt;

  GymDay({
    required this.dayId,
    required this.name,
    required this.exercises,
    this.completed = false,
    this.completedAt,
  });

  factory GymDay.fromJson(Map<String, dynamic> json) {
    return GymDay(
      dayId: json['dayId'] ?? '',
      name: json['name'] ?? '',
      exercises: (json['exercises'] as List<dynamic>?)
          ?.map((e) => GymPlanExercise.fromJson(e as Map<String, dynamic>))
          .toList() ?? [],
      completed: json['completed'] ?? false,
      completedAt: json['completedAt'] != null
          ? DateTime.parse(json['completedAt'])
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'dayId': dayId,
    'name': name,
    'exercises': exercises.map((e) => e.toJson()).toList(),
    'completed': completed,
    'completedAt': completedAt?.toIso8601String(),
  };
}

/// Una sesión de gimnasio ya realizada
class GymHistoryEntry {
  final String id;
  final String planId;
  final String dayId;
  final String dayName;
  final int exercises;
  final int seconds;
  final DateTime completedAt;

  GymHistoryEntry({
    required this.id,
    required this.planId,
    required this.dayId,
    required this.dayName,
    required this.exercises,
    required this.seconds,
    required this.completedAt,
  });

  factory GymHistoryEntry.fromFirestore(Map<String, dynamic> data, String id) {
    return GymHistoryEntry(
      id: id,
      planId: (data['planId'] ?? '').toString(),
      dayId: (data['dayId'] ?? '').toString(),
      dayName: (data['dayName'] ?? 'Sesión').toString(),
      exercises: (data['exercises'] as num?)?.toInt() ?? 0,
      seconds: (data['seconds'] as num?)?.toInt() ?? 0,
      completedAt: data['completedAt'] != null
          ? DateTime.parse(data['completedAt'])
          : DateTime.now(),
    );
  }

  String get duracion {
    final m = seconds ~/ 60;
    if (m < 60) return '$m min';
    // Una sesión de sesenta minutos clavados se lee «1 h», no «1 h 0 min».
    if (m % 60 == 0) return '${m ~/ 60} h';
    return '${m ~/ 60} h ${m % 60} min';
  }
}

class GymPlan {
  final String planId;
  final String uid;
  final String name;
  final List<GymDay> days;
  final DateTime createdAt;
  bool active;

  GymPlan({
    required this.planId,
    required this.uid,
    required this.name,
    required this.days,
    required this.createdAt,
    this.active = true,
  });

  factory GymPlan.fromFirestore(Map<String, dynamic> data, String planId, String uid) {
    return GymPlan(
      planId: planId,
      uid: uid,
      name: data['name'] ?? 'Mi Plan de Gym',
      days: (data['days'] as List<dynamic>?)
          ?.map((d) => GymDay.fromJson(d as Map<String, dynamic>))
          .toList() ?? [],
      createdAt: data['createdAt'] != null
          ? DateTime.parse(data['createdAt'])
          : DateTime.now(),
      active: data['active'] ?? true,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'days': days.map((d) => d.toJson()).toList(),
      'createdAt': createdAt.toIso8601String(),
      'active': active,
    };
  }
}
