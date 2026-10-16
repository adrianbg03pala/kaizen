import 'dart:math';
import '../models/nutrition.dart';
import '../data/food_catalog.dart';

/// Una receta recomendada con su puntuación y el porqué
class Recomendacion {
  final Recipe receta;
  final double puntuacion;

  /// Motivos en lenguaje llano, para enseñárselos al usuario
  final List<String> motivos;

  /// Macros de la receta
  final int kcal;
  final double proteina;

  const Recomendacion({
    required this.receta,
    required this.puntuacion,
    required this.motivos,
    required this.kcal,
    required this.proteina,
  });

  String get motivoPrincipal =>
      motivos.isEmpty ? 'Encaja con tu día' : motivos.first;
}

/// Recomendador de recetas por filtrado basado en contenido.
///
/// No hay historial de otros usuarios del que aprender, así que en vez de
/// filtrado colaborativo se puntúa cada receta contra el estado del día:
///
///   · Encaje calórico: cuánto se acerca a las calorías que quedan
///   · Encaje proteico: prioriza proteína si va corto de ella
///   · Momento del día
///   · Variedad: penaliza lo comido hace poco
///   · Afinidad: premia recetas parecidas a las que suele elegir
///   · Despensa: premia usar lo que ya tiene comprado
///
/// La puntuación es una suma ponderada normalizada a [0, 100].
class RecomendadorRecetas {
  // Pesos de cada criterio. Suman 100.
  static const double pesoCalorias = 32;
  static const double pesoProteina = 26;
  static const double pesoVariedad = 16;
  static const double pesoAfinidad = 16;
  static const double pesoDespensa = 10;

  /// Recomienda recetas para un momento del día.
  ///
  /// [kcalRestantes] y [proteinaRestante] son lo que le queda por comer.
  /// [historial] son los ids de recetas registradas, de la más reciente
  /// a la más antigua.
  static List<Recomendacion> recomendar({
    required String momento,
    required int kcalRestantes,
    required double proteinaRestante,
    List<String> historial = const [],
    Despensa despensa = const Despensa.vacia(),
    List<Recipe> propias = const [],
    List<String> excluirEtiquetas = const [],
    int cuantas = 5,
  }) {
    final candidatas = [
      ...FoodCatalog.recetasDe(momento),
      ...propias.where((r) => r.momento == momento),
    ];
    if (candidatas.isEmpty) return [];

    // Cuántas comidas hace que no se repite cada receta
    final ultimaVez = <String, int>{};
    for (var i = 0; i < historial.length; i++) {
      ultimaVez.putIfAbsent(historial[i], () => i);
    }

    // Con qué frecuencia elige el usuario cada etiqueta
    final afinidad = _afinidadPorEtiqueta(historial, propias);

    final lista = <Recomendacion>[];

    for (final r in candidatas) {
      if (excluirEtiquetas.any(r.etiquetas.contains)) continue;

      final macros = FoodCatalog.macrosReceta(r);
      final motivos = <String>[];

      // ---- 1. Encaje calórico ----
      // 1 cuando clava las calorías restantes, 0 cuando se pasa el doble
      double sCal;
      if (kcalRestantes <= 0) {
        // Ya ha cubierto el día: premia lo más ligero
        sCal = (1 - (macros.kcal / 700).clamp(0.0, 1.0)).toDouble();
        if (macros.kcal < 250) motivos.add('Ligera, ya vas justo de calorías');
      } else {
        final desvio = (macros.kcal - kcalRestantes).abs() / kcalRestantes;
        sCal = (1 - desvio).clamp(0.0, 1.0);
        if (desvio < 0.15) {
          motivos.add('Encaja con las $kcalRestantes kcal que te quedan');
        }
      }

      // ---- 2. Encaje proteico ----
      double sProt;
      if (proteinaRestante <= 0) {
        sProt = 0.5;
      } else {
        sProt = (macros.proteina / proteinaRestante).clamp(0.0, 1.0);
        if (macros.proteina >= proteinaRestante * 0.4) {
          motivos.add('${macros.proteina.round()} g de proteína');
        }
      }

      // ---- 3. Variedad ----
      final posicion = ultimaVez[r.id];
      double sVar;
      if (posicion == null) {
        sVar = 1;
        if (historial.isNotEmpty) motivos.add('No la has probado');
      } else {
        // Cuanto más reciente, más penalización
        sVar = (posicion / 12).clamp(0.0, 1.0);
      }

      // ---- 4. Afinidad con lo que suele comer ----
      var sAfin = 0.0;
      if (r.etiquetas.isNotEmpty) {
        sAfin = r.etiquetas
                .map((e) => afinidad[e] ?? 0.0)
                .reduce((a, b) => a + b) /
            r.etiquetas.length;
      }

      // ---- 5. Ingredientes que ya tiene ----
      var enDespensa = 0;
      for (final i in r.ingredientes) {
        if (despensa.tiene(i.foodId)) enDespensa++;
      }
      final sDesp = r.ingredientes.isEmpty
          ? 0.0
          : enDespensa / r.ingredientes.length;
      if (sDesp >= 0.6) motivos.add('Casi todo lo tienes ya');

      // ---- 6. Tiempo de preparación ----
      if (r.esRapida) motivos.add('Lista en ${r.minutos} minutos');

      final total = sCal * pesoCalorias +
          sProt * pesoProteina +
          sVar * pesoVariedad +
          sAfin * pesoAfinidad +
          sDesp * pesoDespensa;

      lista.add(Recomendacion(
        receta: r,
        puntuacion: total,
        motivos: motivos,
        kcal: macros.kcal,
        proteina: macros.proteina,
      ));
    }

    lista.sort((a, b) => b.puntuacion.compareTo(a.puntuacion));
    return lista.take(cuantas).toList();
  }

  /// Con qué frecuencia el usuario elige recetas de cada etiqueta.
  /// Se normaliza a [0, 1] sobre la etiqueta más elegida.
  static Map<String, double> _afinidadPorEtiqueta(
    List<String> historial,
    List<Recipe> propias,
  ) {
    if (historial.isEmpty) return {};

    final cuenta = <String, int>{};
    for (final id in historial) {
      final r = FoodCatalog.recetaPorId(id) ??
          propias.where((p) => p.id == id).firstOrNull;
      if (r == null) continue;
      for (final e in r.etiquetas) {
        cuenta[e] = (cuenta[e] ?? 0) + 1;
      }
    }
    if (cuenta.isEmpty) return {};

    final maximo = cuenta.values.reduce(max);
    return cuenta.map((k, v) => MapEntry(k, v / maximo));
  }

  /// Sugiere el momento del día según la hora
  static String momentoAhora([DateTime? cuando]) {
    final h = (cuando ?? DateTime.now()).hour;
    if (h < 11) return 'desayuno';
    if (h < 16) return 'comida';
    if (h < 20) return 'snack';
    return 'cena';
  }
}

extension _PrimeroONulo<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
