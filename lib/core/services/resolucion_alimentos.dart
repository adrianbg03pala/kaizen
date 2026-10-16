// Resolucion de ingredientes genericos a productos reales.
//
// Las recetas se escriben con ingredientes genericos ("150 g de pollo")
// porque son estables y legibles. Pero los macros no deben salir de valores
// inventados: se resuelven contra un producto real de Open Food Facts, que
// tiene marca, codigo de barras y una fuente publica detras.
//
// El orden de resolucion es:
//
//   1. El producto que el usuario haya asignado a mano en su despensa.
//   2. Un producto de su cadena habitual, buscado en Open Food Facts.
//   3. Los valores de referencia del catalogo, como ultimo recurso.
//
// El paso 2 se guarda en la despensa, asi que cada ingrediente consulta la
// red una sola vez; a partir de ahi la resolucion es local. Si el usuario
// asigna despues su propio producto, sobrescribe la sugerencia.

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/nutrition.dart';
import '../data/food_catalog.dart';
import '../utils/texto.dart';
import 'open_food_facts_service.dart';
import 'nutrition_service.dart';

/// De donde salen los macros que se estan usando para un ingrediente.
enum OrigenValor {
  /// Producto que el usuario eligio explicitamente para este ingrediente.
  asignado,

  /// Producto de su cadena habitual, encontrado en Open Food Facts.
  sugerido,

  /// Valores de referencia del catalogo. No hay producto real detras.
  referencia,
}

extension OrigenValorX on OrigenValor {
  String get etiqueta => switch (this) {
        OrigenValor.asignado => 'Tu producto',
        OrigenValor.sugerido => 'Sugerido',
        OrigenValor.referencia => 'Valor de referencia',
      };

  /// Si hay un producto real con codigo de barras detras del dato.
  bool get esProductoReal => this != OrigenValor.referencia;
}

/// Resultado de resolver un ingrediente.
class AlimentoResuelto {
  final FoodItem alimento;
  final OrigenValor origen;

  const AlimentoResuelto(this.alimento, this.origen);
}

class ResolucionAlimentos {
  /// Cadenas que se ofrecen como preferencia y la marca que se busca de cada
  /// una en Open Food Facts.
  static const Map<String, String> cadenas = {
    'mercadona': 'Hacendado',
    'carrefour': 'Carrefour',
    'dia': 'Dia',
    'lidl': 'Lidl',
    'alcampo': 'Auchan',
    'eroski': 'Eroski',
  };

  static const String cadenaPorDefecto = 'mercadona';

  /// Valor para quien no tiene preferencia: se busca sin filtrar por marca
  /// y se coge el producto mejor documentado.
  static const String sinPreferencia = 'cualquiera';

  /// Nombre legible de cada cadena, para la interfaz.
  static const Map<String, String> nombres = {
    'mercadona': 'Mercadona',
    'carrefour': 'Carrefour',
    'dia': 'Día',
    'lidl': 'Lidl',
    'alcampo': 'Alcampo',
    'eroski': 'Eroski',
    sinPreferencia: 'Me da igual',
  };

  /// Cache en memoria para no repetir busquedas dentro de una misma sesion.
  static final Map<String, AlimentoResuelto> _cache = {};

  static void limpiarCache() => _cache.clear();

  /// Resuelve un ingrediente generico al producto que toca usar.
  ///
  /// [despensa] son las asignaciones que ya tiene el usuario. Si se resuelve
  /// contra Open Food Facts, el producto encontrado se guarda para que la
  /// proxima vez no haga falta consultar la red.
  static Future<AlimentoResuelto> resolver({
    required String uid,
    required String ingredienteId,
    required Despensa despensa,
    String? cadena,
    bool permitirRed = true,
  }) async {
    final generico = FoodCatalog.porId(ingredienteId);

    // 1) Lo que ya esta en la despensa: elegido por el usuario o guardado
    //    de una resolucion anterior.
    final deDespensa = despensa.equivalencias[ingredienteId];
    if (deDespensa != null) {
      return AlimentoResuelto(
        deDespensa,
        deDespensa.origen == 'sugerido'
            ? OrigenValor.sugerido
            : OrigenValor.asignado,
      );
    }

    final clave = '$ingredienteId|${cadena ?? cadenaPorDefecto}';
    final enCache = _cache[clave];
    if (enCache != null) return enCache;

    // 2) Buscar en Open Food Facts un producto de su cadena habitual.
    if (permitirRed && generico != null) {
      final elegida = cadena ?? cadenaPorDefecto;
      final marca = elegida == sinPreferencia ? null : cadenas[elegida];
      final encontrado = await _buscarEnCadena(generico.nombre, marca);
      debugPrint(encontrado == null
          ? 'Resolucion: "${generico.nombre}" sin producto real'
          : 'Resolucion: "${generico.nombre}" -> ${encontrado.nombre} '
              '(${encontrado.marca ?? "sin marca"}, '
              '${encontrado.kcal100} kcal)');
      if (encontrado != null) {
        final resuelto = AlimentoResuelto(encontrado, OrigenValor.sugerido);
        _cache[clave] = resuelto;
        // Se recuerda para no volver a consultar la red por este ingrediente.
        unawaited(_recordar(uid, ingredienteId, encontrado, 'sugerido'));
        return resuelto;
      }
    }

    // 3) Ultimo recurso: los valores de referencia del catalogo.
    return AlimentoResuelto(
      generico ?? _desconocido(ingredienteId),
      OrigenValor.referencia,
    );
  }

  /// Resuelve varios ingredientes a la vez.
  ///
  /// Se lanzan todas las consultas en paralelo: una receta de ocho
  /// ingredientes tarda lo que la mas lenta, no la suma de las ocho.
  static Future<Map<String, AlimentoResuelto>> resolverVarios({
    required String uid,
    required List<String> ingredientes,
    required Despensa despensa,
    String? cadena,
  }) async {
    final unicos = ingredientes.toSet().toList();
    final resultados = await Future.wait(unicos.map((id) => resolver(
          uid: uid,
          ingredienteId: id,
          despensa: despensa,
          cadena: cadena,
        )));
    return {for (var i = 0; i < unicos.length; i++) unicos[i]: resultados[i]};
  }

  static Future<void> _recordar(
      String uid, String ingredienteId, FoodItem producto, String origen) async {
    try {
      await NutritionService.asignarDespensa(
        uid,
        ingredienteId,
        FoodItem(
          id: producto.id,
          nombre: producto.nombre,
          categoria: producto.categoria,
          kcal100: producto.kcal100,
          proteina100: producto.proteina100,
          carbos100: producto.carbos100,
          grasa100: producto.grasa100,
          formato: producto.formato,
          gramosFormato: producto.gramosFormato,
          racionG: producto.racionG,
          marca: producto.marca,
          codigoBarras: producto.codigoBarras,
          origen: origen,
        ),
      );
    } catch (e) {
      debugPrint('No se pudo recordar el producto de $ingredienteId: $e');
    }
  }

  /// Busca el producto que mejor representa un ingrediente.
  ///
  /// Se intenta en tres pasadas, de más a menos específico:
  ///
  ///   1. El ingrediente entre los productos de esa marca (faceta de marca).
  ///   2. El ingrediente sin filtro, quedándose con uno de la marca si lo hay.
  ///   3. El ingrediente sin filtro, el mejor documentado sea de quien sea.
  ///
  /// La primera pasada es la buena: buscar "arroz" filtrando por marca
  /// Hacendado encuentra "Arroz largo", que una búsqueda de texto por
  /// "Hacendado arroz" no devolvería porque la marca no está en el nombre.
  static Future<FoodItem?> _buscarEnCadena(
      String ingrediente, String? marca) async {
    final palabras = palabrasClave(ingrediente);
    if (palabras.isEmpty) return null;

    try {
      final candidatos = <FoodItem>[];

      // ---- 1) Filtrando por la marca de su cadena ----
      if (marca != null) {
        candidatos.addAll(
            await OpenFoodFactsService.buscar(ingrediente, marca: marca));
      }

      // ---- 2) Sin filtro, para cuando la cadena no tiene ese producto ----
      if (candidatos.isEmpty) {
        candidatos.addAll(await OpenFoodFactsService.buscar(ingrediente));
      }

      if (candidatos.isEmpty) return null;
      final elegido = _mejor(candidatos, palabras: palabras, marca: marca);
      return identical(elegido, _sinCoincidencia) ? null : elegido;
    } catch (e) {
      debugPrint('Error resolviendo "$ingrediente": $e');
      return null;
    }
  }

  /// Elige el candidato que mejor representa al ingrediente.
  ///
  /// No se exige que el nombre contenga todas las palabras del ingrediente:
  /// eso descartaba resultados válidos, porque el catálogo dice "Copos de
  /// avena" y el producto puede llamarse "Avena integral". Se puntúa cuántas
  /// coinciden y se desempata con lo completa que esté la ficha, que en una
  /// base colaborativa varía mucho de un producto a otro.
  static FoodItem _mejor(
    List<FoodItem> candidatos, {
    List<String> palabras = const [],
    String? marca,
  }) {
    int puntos(FoodItem p) {
      final nombre = normalizar(p.nombre);
      var n = 0;

      // Lo que más pesa: parecerse al ingrediente que buscamos.
      for (final w in palabras) {
        if (nombre.contains(w)) n += 10;
      }
      // Ser de la marca de su súper.
      if (marca != null &&
          (p.marca ?? '').toLowerCase().contains(marca.toLowerCase())) {
        n += 6;
      }
      // Y tener la ficha bien rellenada.
      if (p.kcal100 > 0) n += 3;
      if (p.proteina100 > 0) n++;
      if (p.carbos100 > 0) n++;
      if (p.grasa100 > 0) n++;
      if (p.gramosFormato > 0) n += 2;
      if ((p.codigoBarras ?? '').isNotEmpty) n++;

      // Los nombres cortos suelen ser el producto base y no una variante
      // rara, así que a igualdad de todo lo demás se prefieren.
      if (nombre.length < 25) n++;
      return n;
    }

    final mejor = candidatos.reduce((a, b) => puntos(b) > puntos(a) ? b : a);

    // Si no coincide ni una palabra, no es el producto: mejor admitir que
    // no se ha encontrado que registrar algo que no tiene nada que ver.
    if (palabras.isNotEmpty) {
      final nombre = normalizar(mejor.nombre);
      if (!palabras.any(nombre.contains)) return _sinCoincidencia;
    }
    return mejor;
  }

  /// Marca de que ningún candidato se parecía al ingrediente.
  static final FoodItem _sinCoincidencia = _desconocido('');

  static FoodItem _desconocido(String id) => FoodItem(
        id: id,
        nombre: id,
        categoria: 'otros',
        formato: '100 g',
        gramosFormato: 100,
        kcal100: 0,
        proteina100: 0,
        carbos100: 0,
        grasa100: 0,
      );
}
