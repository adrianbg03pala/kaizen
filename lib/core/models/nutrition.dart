import 'dart:math';
import '../utils/fechas.dart';

/// Alimento: del catálogo, escaneado de Open Food Facts o creado a mano.
///
/// Distingue entre el **envase** que compras (1 L de aceite) y la **ración**
/// que te comes (10 g), para poder calcular cuántos paquetes hacen falta
/// en la lista de la compra.
class FoodItem {
  final String id;
  final String nombre;
  final String categoria;

  /// Calorías por 100 g (o por 100 ml en líquidos)
  final int kcal100;
  final double proteina100;
  final double carbos100;
  final double grasa100;

  /// Descripción del envase: "1 kg", "docena", "500 g"
  final String formato;

  /// Contenido del envase en gramos. Es lo que permite calcular
  /// cuántos envases hay que comprar.
  final int gramosFormato;

  /// Ración habitual en gramos
  final int racionG;

  /// Marca, si viene de Open Food Facts
  final String? marca;

  /// Código de barras, si lo tiene
  final String? codigoBarras;

  /// De dónde salió: 'catalogo' | 'openfoodfacts' | 'usuario'
  final String origen;

  const FoodItem({
    required this.id,
    required this.nombre,
    required this.categoria,
    required this.kcal100,
    required this.proteina100,
    required this.carbos100,
    required this.grasa100,
    required this.formato,
    required this.gramosFormato,
    this.racionG = 100,
    this.marca,
    this.codigoBarras,
    this.origen = 'catalogo',
  });

  int kcalPara(int gramos) => (kcal100 * gramos / 100).round();
  double proteinaPara(int gramos) => proteina100 * gramos / 100;
  double carbosPara(int gramos) => carbos100 * gramos / 100;
  double grasaPara(int gramos) => grasa100 * gramos / 100;

  /// Cuántos envases hay que comprar para cubrir [gramos]
  int envasesPara(int gramos) =>
      gramosFormato <= 0 ? 1 : (gramos / gramosFormato).ceil();

  /// Nombre con marca, para los productos escaneados
  String get nombreCompleto =>
      marca == null || marca!.isEmpty ? nombre : '$nombre · $marca';

  factory FoodItem.fromFirestore(Map<String, dynamic> d, String id) {
    return FoodItem(
      id: id,
      nombre: (d['nombre'] ?? '').toString(),
      categoria: (d['categoria'] ?? 'Otros').toString(),
      kcal100: (d['kcal100'] as num?)?.toInt() ?? 0,
      proteina100: (d['proteina100'] as num?)?.toDouble() ?? 0,
      carbos100: (d['carbos100'] as num?)?.toDouble() ?? 0,
      grasa100: (d['grasa100'] as num?)?.toDouble() ?? 0,
      formato: (d['formato'] ?? '').toString(),
      gramosFormato: (d['gramosFormato'] as num?)?.toInt() ?? 0,
      racionG: (d['racionG'] as num?)?.toInt() ?? 100,
      marca: d['marca'],
      codigoBarras: d['codigoBarras'],
      origen: (d['origen'] ?? 'usuario').toString(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'nombre': nombre,
        'categoria': categoria,
        'kcal100': kcal100,
        'proteina100': proteina100,
        'carbos100': carbos100,
        'grasa100': grasa100,
        'formato': formato,
        'gramosFormato': gramosFormato,
        'racionG': racionG,
        'marca': marca,
        'codigoBarras': codigoBarras,
        'origen': origen,
      };
}

/// Una entrada del diario de comidas
class FoodLogEntry {
  final String id;
  final String foodId;
  final String nombre;
  final int gramos;
  final int kcal;
  final double proteina;
  final double carbos;
  final double grasa;

  /// 'desayuno' | 'comida' | 'cena' | 'snack'
  final String momento;
  final DateTime fecha;

  FoodLogEntry({
    required this.id,
    required this.foodId,
    required this.nombre,
    required this.gramos,
    required this.kcal,
    required this.proteina,
    required this.carbos,
    required this.grasa,
    required this.momento,
    required this.fecha,
  });

  factory FoodLogEntry.desde(
    FoodItem alimento,
    int gramos,
    String momento, {
    DateTime? fecha,
  }) {
    return FoodLogEntry(
      id: '',
      foodId: alimento.id,
      nombre: alimento.nombreCompleto,
      gramos: gramos,
      kcal: alimento.kcalPara(gramos),
      proteina: alimento.proteinaPara(gramos),
      carbos: alimento.carbosPara(gramos),
      grasa: alimento.grasaPara(gramos),
      momento: momento,
      fecha: fecha ?? DateTime.now(),
    );
  }

  String get dia => Fechas.clave(fecha);

  factory FoodLogEntry.fromFirestore(Map<String, dynamic> d, String id) {
    return FoodLogEntry(
      id: id,
      foodId: (d['foodId'] ?? '').toString(),
      nombre: (d['nombre'] ?? '').toString(),
      gramos: (d['gramos'] as num?)?.toInt() ?? 0,
      kcal: (d['kcal'] as num?)?.toInt() ?? 0,
      proteina: (d['proteina'] as num?)?.toDouble() ?? 0,
      carbos: (d['carbos'] as num?)?.toDouble() ?? 0,
      grasa: (d['grasa'] as num?)?.toDouble() ?? 0,
      momento: (d['momento'] ?? 'snack').toString(),
      fecha: d['fecha'] != null ? DateTime.parse(d['fecha']) : DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'foodId': foodId,
        'nombre': nombre,
        'gramos': gramos,
        'kcal': kcal,
        'proteina': proteina,
        'carbos': carbos,
        'grasa': grasa,
        'momento': momento,
        'fecha': fecha.toIso8601String(),
        'dia': dia,
      };
}

/// Ingrediente de una receta
class RecipeIngredient {
  final String foodId;
  final int gramos;
  const RecipeIngredient(this.foodId, this.gramos);
}

/// Receta del catálogo o creada por el usuario
class Recipe {
  final String id;
  final String nombre;

  /// 'desayuno' | 'comida' | 'cena' | 'snack'
  final String momento;
  final int minutos;
  final List<RecipeIngredient> ingredientes;
  final List<String> pasos;

  /// vegetariano · alto_proteina · rapido · ligera · dulce_sano
  final List<String> etiquetas;

  /// Cuántas raciones salen. Los muffins salen 6, un plato de pasta 1.
  /// Los ingredientes son del total; las calorías se muestran por ración.
  final int raciones;

  /// true si la creó el usuario
  final bool propia;

  const Recipe({
    required this.id,
    required this.nombre,
    required this.momento,
    required this.minutos,
    required this.ingredientes,
    required this.pasos,
    this.etiquetas = const [],
    this.raciones = 1,
    this.propia = false,
  });

  bool get esParaCompartir => raciones > 1;

  bool get esVegetariana => etiquetas.contains('vegetariano');
  bool get esRapida => etiquetas.contains('rapido') || minutos <= 10;

  factory Recipe.fromFirestore(Map<String, dynamic> d, String id) {
    return Recipe(
      id: id,
      nombre: (d['nombre'] ?? '').toString(),
      momento: (d['momento'] ?? 'comida').toString(),
      minutos: (d['minutos'] as num?)?.toInt() ?? 15,
      ingredientes: ((d['ingredientes'] as List<dynamic>?) ?? [])
          .map((e) => RecipeIngredient(
                (e['foodId'] ?? '').toString(),
                (e['gramos'] as num?)?.toInt() ?? 0,
              ))
          .toList(),
      pasos: ((d['pasos'] as List<dynamic>?) ?? [])
          .map((e) => e.toString())
          .toList(),
      etiquetas: ((d['etiquetas'] as List<dynamic>?) ?? [])
          .map((e) => e.toString())
          .toList(),
      raciones: (d['raciones'] as num?)?.toInt() ?? 1,
      propia: true,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'nombre': nombre,
        'momento': momento,
        'minutos': minutos,
        'ingredientes': ingredientes
            .map((i) => {'foodId': i.foodId, 'gramos': i.gramos})
            .toList(),
        'pasos': pasos,
        'etiquetas': etiquetas,
        'raciones': raciones,
        'creada': DateTime.now().toIso8601String(),
      };
}

/// Despensa: qué producto real usa el usuario para cada ingrediente genérico.
///
/// La receta dice "100 g de arroz"; si el usuario ha escaneado su arroz,
/// se usan sus calorías en vez de las del alimento genérico.
class Despensa {
  /// ingrediente genérico -> producto real del usuario
  final Map<String, FoodItem> equivalencias;

  const Despensa(this.equivalencias);

  const Despensa.vacia() : equivalencias = const {};

  /// Devuelve el producto que toca usar para un ingrediente
  FoodItem? resolver(String foodId, FoodItem? generico) =>
      equivalencias[foodId] ?? generico;

  bool tiene(String foodId) => equivalencias.containsKey(foodId);

  int get cuantos => equivalencias.length;
}

/// Línea de la lista de la compra semanal
class ShoppingItem {
  final String foodId;
  final String nombre;
  final String formato;

  /// Gramos que necesitas en la semana
  final int gramosNecesarios;

  /// Envases que hay que comprar
  final int envases;

  bool comprado;

  ShoppingItem({
    required this.foodId,
    required this.nombre,
    required this.formato,
    this.gramosNecesarios = 0,
    this.envases = 1,
    this.comprado = false,
  });

  /// "2 × 1 kg" o "1 kg"
  String get cantidad => envases > 1 ? '$envases × $formato' : formato;

  factory ShoppingItem.fromFirestore(Map<String, dynamic> d) => ShoppingItem(
        foodId: (d['foodId'] ?? '').toString(),
        nombre: (d['nombre'] ?? '').toString(),
        formato: (d['formato'] ?? '').toString(),
        gramosNecesarios: (d['gramosNecesarios'] as num?)?.toInt() ?? 0,
        envases: (d['envases'] as num?)?.toInt() ?? 1,
        comprado: d['comprado'] ?? false,
      );

  Map<String, dynamic> toFirestore() => {
        'foodId': foodId,
        'nombre': nombre,
        'formato': formato,
        'gramosNecesarios': gramosNecesarios,
        'envases': envases,
        'comprado': comprado,
      };
}

/// Vasos de agua de un día
class WaterLog {
  final String dia;
  final int vasos;

  /// Mililitros por vaso
  static const int mlPorVaso = 250;

  const WaterLog({required this.dia, required this.vasos});

  int get ml => vasos * mlPorVaso;
  double get litros => ml / 1000;

  Map<String, dynamic> toFirestore() => {'dia': dia, 'vasos': vasos};
}

/// Pesaje corporal
class WeightLog {
  final String id;
  final double kg;
  final DateTime fecha;

  const WeightLog({required this.id, required this.kg, required this.fecha});

  String get dia => Fechas.clave(fecha);

  factory WeightLog.fromFirestore(Map<String, dynamic> d, String id) =>
      WeightLog(
        id: id,
        kg: (d['kg'] as num?)?.toDouble() ?? 0,
        fecha: d['fecha'] != null
            ? DateTime.parse(d['fecha'])
            : DateTime.now(),
      );

  Map<String, dynamic> toFirestore() => {
        'kg': kg,
        'fecha': fecha.toIso8601String(),
        'dia': dia,
      };
}

/// Objetivos diarios de macronutrientes
class ObjetivosMacros {
  final int kcal;
  final int proteinaG;
  final int carbosG;
  final int grasaG;

  const ObjetivosMacros({
    required this.kcal,
    required this.proteinaG,
    required this.carbosG,
    required this.grasaG,
  });

  /// Reparto según objetivo.
  ///
  /// La proteína se fija por peso corporal (1,6–2,2 g/kg según el objetivo,
  /// que es el rango con respaldo en la literatura para gente que entrena),
  /// la grasa cubre un 25-30% de las calorías y el resto van a hidratos.
  factory ObjetivosMacros.calcular({
    required int kcal,
    required double pesoKg,
    required String objetivo,
  }) {
    final gPorKg = switch (objetivo) {
      'perder' => 2.2, // más proteína para conservar músculo en déficit
      'ganar' => 1.8,
      _ => 1.8,
    };

    final proteina = (pesoKg * gPorKg).round();
    final kcalProteina = proteina * 4;

    final porcentajeGrasa = objetivo == 'perder' ? 0.25 : 0.28;
    final grasa = (kcal * porcentajeGrasa / 9).round();
    final kcalGrasa = grasa * 9;

    final kcalCarbos = max(0, kcal - kcalProteina - kcalGrasa);
    final carbos = (kcalCarbos / 4).round();

    return ObjetivosMacros(
      kcal: kcal,
      proteinaG: proteina,
      carbosG: carbos,
      grasaG: grasa,
    );
  }
}
