/// Preferencias del usuario: qué disciplina entrena y su configuración.
class UserPreferences {
  final String uid;

  /// 'gym' o 'running'
  final String trainingType;
  final bool wantsNutrition;
  final bool onboardingCompleted;

  // ---------- Running ----------
  /// '5k' o '10k'
  final String? distance;
  /// 3, 4 o 5
  final int? daysPerWeekRunning;

  // ---------- Nutrición ----------
  final double? weightKg;
  final int? heightCm;
  final int? age;
  /// 'hombre' | 'mujer' | 'no_indicado'
  ///
  /// El valor 'no_indicado' corresponde a quien prefiere no declararlo. No es
  /// lo mismo que null: null significa que no se ha preguntado, porque el
  /// usuario no activo el seguimiento nutricional.
  final String? sex;
  /// 'perder' | 'mantener' | 'ganar'
  final String? nutritionGoal;

  /// Cadena de supermercado habitual. Se usa para resolver los
  /// ingredientes genericos contra productos reales de esa marca.
  final String? cadenaHabitual;
  /// 'sedentario' | 'ligero' | 'moderado' | 'alto'
  final String? activityLevel;
  /// Objetivo calórico diario calculado
  final int? dailyCalories;

  final DateTime createdAt;
  final DateTime? updatedAt;

  UserPreferences({
    required this.uid,
    required this.trainingType,
    required this.wantsNutrition,
    required this.onboardingCompleted,
    this.distance,
    this.daysPerWeekRunning,
    this.weightKg,
    this.heightCm,
    this.age,
    this.sex,
    this.nutritionGoal,
    this.cadenaHabitual,
    this.activityLevel,
    this.dailyCalories,
    required this.createdAt,
    this.updatedAt,
  });

  bool get isGym => trainingType == 'gym';
  bool get isRunning => trainingType == 'running';

  factory UserPreferences.fromFirestore(Map<String, dynamic> data, String uid) {
    // 'musculacion' era el valor antiguo; lo tratamos como 'gym'
    var type = (data['trainingType'] ?? 'gym').toString();
    if (type == 'musculacion') type = 'gym';

    return UserPreferences(
      uid: uid,
      trainingType: type,
      wantsNutrition: data['wantsNutrition'] ?? false,
      onboardingCompleted: data['onboardingCompleted'] ?? false,
      distance: data['distance'],
      daysPerWeekRunning: data['daysPerWeekRunning'],
      weightKg: (data['weightKg'] as num?)?.toDouble(),
      heightCm: (data['heightCm'] as num?)?.toInt(),
      age: (data['age'] as num?)?.toInt(),
      sex: data['sex'],
      nutritionGoal: data['nutritionGoal'],
      cadenaHabitual: data['cadenaHabitual'],
      activityLevel: data['activityLevel'],
      dailyCalories: (data['dailyCalories'] as num?)?.toInt(),
      createdAt: data['createdAt'] != null
          ? DateTime.parse(data['createdAt'])
          : DateTime.now(),
      updatedAt:
          data['updatedAt'] != null ? DateTime.parse(data['updatedAt']) : null,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'trainingType': trainingType,
      'wantsNutrition': wantsNutrition,
      'onboardingCompleted': onboardingCompleted,
      'distance': distance,
      'daysPerWeekRunning': daysPerWeekRunning,
      'weightKg': weightKg,
      'heightCm': heightCm,
      'age': age,
      'sex': sex,
      'nutritionGoal': nutritionGoal,
      'cadenaHabitual': cadenaHabitual,
      'activityLevel': activityLevel,
      'dailyCalories': dailyCalories,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': DateTime.now().toIso8601String(),
    };
  }

  UserPreferences copyWith({
    String? trainingType,
    bool? wantsNutrition,
    bool? onboardingCompleted,
    String? distance,
    int? daysPerWeekRunning,
    double? weightKg,
    int? heightCm,
    int? age,
    String? sex,
    String? nutritionGoal,
    String? cadenaHabitual,
    String? activityLevel,
    int? dailyCalories,
  }) {
    return UserPreferences(
      uid: uid,
      trainingType: trainingType ?? this.trainingType,
      wantsNutrition: wantsNutrition ?? this.wantsNutrition,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      distance: distance ?? this.distance,
      daysPerWeekRunning: daysPerWeekRunning ?? this.daysPerWeekRunning,
      weightKg: weightKg ?? this.weightKg,
      heightCm: heightCm ?? this.heightCm,
      age: age ?? this.age,
      sex: sex ?? this.sex,
      nutritionGoal: nutritionGoal ?? this.nutritionGoal,
      cadenaHabitual: cadenaHabitual ?? this.cadenaHabitual,
      activityLevel: activityLevel ?? this.activityLevel,
      dailyCalories: dailyCalories ?? this.dailyCalories,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  /// Constante de la ecuacion de Mifflin-St Jeor que depende del sexo.
  ///
  /// La formula original solo contempla dos valores, +5 y -161. Para quien
  /// prefiere no declararlo se emplea el punto medio, -78, que reparte por
  /// igual el error maximo posible en lugar de asumir de forma tacita uno de
  /// los dos casos. La diferencia respecto a cualquiera de los extremos es de
  /// 83 kcal en el metabolismo basal.
  ///
  /// Se escribe de forma explicita, sin valor por defecto que absorba lo
  /// desconocido, para que un sexo no contemplado no se confunda en silencio
  /// con uno de los previstos.
  static double constanteMifflin(String sexo) => switch (sexo) {
        'hombre' => 5,
        'mujer' => -161,
        'no_indicado' => -78,
        _ => -78,
      };

  /// Indica si el objetivo calorico se ha calculado sin conocer el sexo, en
  /// cuyo caso su precision es menor y conviene advertirlo en la interfaz.
  static bool esEstimacionAproximada(String? sexo) =>
      sexo == null || (sexo != 'hombre' && sexo != 'mujer');

  /// Calorías diarias con Mifflin-St Jeor + factor de actividad.
  static int calcularCalorias({
    required double pesoKg,
    required int alturaCm,
    required int edad,
    required String sexo,
    required String objetivo,
    required String actividad,
  }) {
    final tmb = (10 * pesoKg) +
        (6.25 * alturaCm) -
        (5 * edad) +
        constanteMifflin(sexo);

    final factor = switch (actividad) {
      'sedentario' => 1.2,
      'ligero' => 1.375,
      'moderado' => 1.55,
      'alto' => 1.725,
      _ => 1.375,
    };

    var total = tmb * factor;

    total += switch (objetivo) {
      'perder' => -400,
      'ganar' => 350,
      _ => 0,
    };

    return total.round();
  }
}
