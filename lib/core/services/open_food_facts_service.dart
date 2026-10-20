import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/nutrition.dart';
import '../utils/texto.dart';
import 'package:flutter/foundation.dart';

/// Acceso a Open Food Facts.
///
/// Base de datos colaborativa y abierta con más de 3 millones de productos,
/// muchos españoles. No necesita clave de API.
///
/// Los datos vienen de aportaciones de usuarios, así que hay que
/// desconfiar: faltan campos, hay unidades raras y nombres vacíos.
/// Todo lo que entra pasa por [_construir], que descarta lo inservible.
class OpenFoodFactsService {
  /// La documentación pide identificar la aplicación en el User-Agent
  static const Map<String, String> _cabeceras = {
    'User-Agent': 'KAIZEN/1.0 (TFG; contacto via app)',
  };

  static const _tiempoLimite = Duration(seconds: 20);

  /// Si la última llamada llegó al servidor. Sirve para distinguir
  /// "no hay resultados" de "no hay internet".
  static bool ultimaConsultaOk = true;

  /// Campos que pedimos, para no descargar la ficha entera
  static const _campos =
      'code,product_name,product_name_es,generic_name,generic_name_es,'
      'brands,quantity,categories_tags,nutriments,image_small_url,'
      'nutriscore_grade';

  // ==========================================================
  //  BÚSQUEDA POR TEXTO
  // ==========================================================
  /// Busca productos por texto.
  ///
  /// [marca] filtra por marca usando la faceta de Open Food Facts, no
  /// metiéndola en el texto de búsqueda. Es una diferencia importante:
  /// buscar "Hacendado arroz" como texto exige que ambas palabras estén en
  /// el nombre del producto, y Mercadona lo llama simplemente "Arroz largo".
  /// Con la faceta se busca "arroz" entre los productos cuya marca sea
  /// Hacendado, que es lo que de verdad queremos.
  static Future<List<FoodItem>> buscar(
    String texto, {
    int pagina = 1,
    String? marca,
  }) async {
    final q = texto.trim();
    if (q.length < 2) return [];

    // Se intenta primero Search-a-licious y, si no responde, el endpoint
    // antiguo. Ver la nota de [_buscarSearchalicious] sobre por qué.
    var productos = await _buscarSearchalicious(q, pagina);
    if (productos.isEmpty) {
      productos = await _buscarLegacy(q, pagina, marca);
    }

    try {
      final resultado = <FoodItem>[];
      for (final p in productos) {
        final item = _construir(p);
        if (item != null) resultado.add(item);
      }

      // El filtro por marca se aplica aquí y no en la consulta:
      // Search-a-licious no comparte la sintaxis de facetas del endpoint
      // antiguo, y filtrar en local sobre 50 resultados es inmediato.
      if (marca != null && marca.trim().isNotEmpty) {
        final m = normalizar(marca);
        final deLaMarca = resultado
            .where((p) => normalizar(p.marca ?? '').contains(m))
            .toList();
        if (deLaMarca.isNotEmpty) return deLaMarca;
      }

      // Se ordena aquí y no en la API: pedirle a Open Food Facts que ordene
      // una búsqueda de texto la ralentiza mucho y llega a agotar el tiempo
      // de espera. Con 50 resultados, ordenar en el móvil es instantáneo.
      resultado.sort((a, b) => _calidad(b).compareTo(_calidad(a)));

      debugPrint('OFF "$q"${marca == null ? "" : " [$marca]"}: '
          '${productos.length} recibidos, ${resultado.length} validos');

      return resultado;
    } catch (e) {
      ultimaConsultaOk = false;
      debugPrint('Error buscando en Open Food Facts: $e');
      return [];
    }
  }

  /// Búsqueda de texto contra Search-a-licious.
  ///
  /// Open Food Facts retiró el motor de búsqueda por texto de su API: la
  /// documentación oficial dice que "full-text search is not available in
  /// the v2 or v3 server-side API" y que el endpoint clásico
  /// `/cgi/search.pl` ya no se recomienda para integraciones nuevas. En la
  /// práctica devuelve errores 503, que es lo que dejó el buscador de la
  /// aplicación sin resultados mientras el escáner seguía funcionando: el
  /// escáner usa `/api/v2/product/`, que sí sigue operativo.
  ///
  /// El sustituto oficial es Search-a-licious, servido por Elasticsearch.
  /// Devuelve los productos en `hits` en lugar de en `products`, pero los
  /// campos de cada producto son los mismos.
  static Future<List<Map<String, dynamic>>> _buscarSearchalicious(
      String q, int pagina) async {
    final uri = Uri.https('search.openfoodfacts.org', '/search', {
      'q': q,
      'langs': 'es,en',
      'page_size': '50',
      'page': '$pagina',
      'fields': _campos,
    });

    try {
      final r =
          await http.get(uri, headers: _cabeceras).timeout(_tiempoLimite);
      if (r.statusCode != 200) {
        debugPrint('Search-a-licious devolvió ${r.statusCode}');
        return [];
      }
      ultimaConsultaOk = true;

      final json = jsonDecode(utf8.decode(r.bodyBytes));
      final hits = (json['hits'] as List<dynamic>?) ?? [];
      return hits.cast<Map<String, dynamic>>();
    } catch (e) {
      debugPrint('Search-a-licious no disponible: $e');
      return [];
    }
  }

  /// Endpoint antiguo, como respaldo mientras siga en pie.
  static Future<List<Map<String, dynamic>>> _buscarLegacy(
      String q, int pagina, String? marca) async {
    final params = {
      'search_terms': q,
      'search_simple': '1',
      'action': 'process',
      'json': '1',
      'page_size': '50',
      'page': '$pagina',
      'fields': _campos,
    };

    if (marca != null && marca.trim().isNotEmpty) {
      params['tagtype_0'] = 'brands';
      params['tag_contains_0'] = 'contains';
      params['tag_0'] = marca.trim();
    }

    final uri = Uri.https('es.openfoodfacts.org', '/cgi/search.pl', params);

    try {
      final r =
          await http.get(uri, headers: _cabeceras).timeout(_tiempoLimite);
      if (r.statusCode != 200) {
        debugPrint('Endpoint antiguo devolvió ${r.statusCode}');
        return [];
      }
      ultimaConsultaOk = true;

      final json = jsonDecode(utf8.decode(r.bodyBytes));
      final productos = (json['products'] as List<dynamic>?) ?? [];
      return productos.cast<Map<String, dynamic>>();
    } catch (e) {
      ultimaConsultaOk = false;
      debugPrint('Endpoint antiguo no disponible: $e');
      return [];
    }
  }

  // ==========================================================
  //  BÚSQUEDA POR CÓDIGO DE BARRAS
  // ==========================================================
  static Future<FoodItem?> porCodigoBarras(String codigo) async {
    final limpio = codigo.trim();
    if (limpio.isEmpty) return null;

    final uri = Uri.https(
      'world.openfoodfacts.org',
      '/api/v2/product/$limpio.json',
      {'fields': _campos},
    );

    try {
      final r = await http
          .get(uri, headers: _cabeceras)
          .timeout(_tiempoLimite);

      ultimaConsultaOk = true;
      if (r.statusCode == 404) return null;
      if (r.statusCode != 200) {
        return null;
      }

      final json = jsonDecode(utf8.decode(r.bodyBytes));
      if (json['status'] != 1) return null;

      return _construir(json['product'] as Map<String, dynamic>);
    } catch (e) {
      ultimaConsultaOk = false;
      debugPrint('Error leyendo código de barras: $e');
      return null;
    }
  }

  // ==========================================================
  //  LIMPIEZA DE DATOS
  // ==========================================================

  /// Convierte un producto de Open Food Facts en un [FoodItem].
  /// Devuelve null si le faltan datos imprescindibles.
  static FoodItem? _construir(Map<String, dynamic> p) {
    // Muchas fichas solo rellenan uno de estos campos.
    final nombre = _texto(p['product_name_es']) ??
        _texto(p['product_name']) ??
        _texto(p['generic_name_es']) ??
        _texto(p['generic_name']);
    if (nombre == null) return null;

    final nutr = (p['nutriments'] as Map<String, dynamic>?) ?? {};

    // Las calorías pueden venir en kcal o solo en kJ
    var kcal = _numero(nutr['energy-kcal_100g']);
    if (kcal == null) {
      final kj = _numero(nutr['energy_100g']) ?? _numero(nutr['energy-kj_100g']);
      if (kj != null) kcal = kj / 4.184;
    }
    // Se descartan las fichas sin dato de energía, porque sin él no se puede
    // llevar un diario. El cero, en cambio, es un valor legítimo: el agua,
    // las infusiones, el café solo o los refrescos sin azúcar aportan cero
    // calorías por cada 100 g y son alimentos perfectamente registrables.
    // Descartarlos hacía que el escáner no reconociera una botella de agua.
    //
    // La distinción funciona porque kcal solo es null cuando la ficha no
    // declara energía: si trae un cero, es que alguien lo ha declarado.
    //
    // El tope son 950: la grasa pura ronda las 900 kcal por 100 g, y un
    // límite de 900 justo dejaba fuera los aceites, que es el caso real que
    // lo destapó. Por encima de 950 no hay alimento posible, así que lo que
    // aparezca ahí es un error de la ficha.
    if (kcal == null || kcal < 0 || kcal > 950) return null;

    final proteina = _numero(nutr['proteins_100g']) ?? 0;
    final carbos = _numero(nutr['carbohydrates_100g']) ?? 0;
    final grasa = _numero(nutr['fat_100g']) ?? 0;

    // Descarta fichas incoherentes: los macros no pueden pasar de 100 g
    if (proteina + carbos + grasa > 105) return null;

    final codigo = _texto(p['code']);
    final marca = _texto(p['brands'])?.split(',').first.trim();
    final cantidad = _texto(p['quantity']);
    final gramos = _gramosDe(cantidad);

    return FoodItem(
      id: 'off_${codigo ?? nombre.hashCode}',
      nombre: _acortar(nombre),
      categoria: _categoria(p),
      kcal100: kcal.round(),
      proteina100: _redondear(proteina),
      carbos100: _redondear(carbos),
      grasa100: _redondear(grasa),
      formato: cantidad ?? '100 g',
      gramosFormato: gramos,
      racionG: _racionSugerida(gramos),
      marca: marca,
      codigoBarras: codigo,
      origen: 'openfoodfacts',
    );
  }

  // ==========================================================
  //  BÚSQUEDA MANUAL
  // ==========================================================
  /// Filtra y ordena los resultados para una búsqueda escrita por el usuario.
  ///
  /// Es distinto de resolver el ingrediente de una receta. Aquí la persona
  /// sabe lo que busca: si escribe "pechuga" espera ver pechugas, en el mismo
  /// orden en que las esperaría en cualquier buscador. El motor de Open Food
  /// Facts hace coincidencias laxas y devuelve productos que no contienen el
  /// término, así que se descartan.
  static List<FoodItem> pertinentes(List<FoodItem> productos, String consulta) {
    final q = normalizar(consulta.trim());
    if (q.isEmpty) return productos;

    final validos = productos.where((p) {
      final nombre = normalizar(p.nombre);
      final marca = normalizar(p.marca ?? '');
      return nombre.contains(q) || marca.contains(q);
    }).toList();

    validos.sort((a, b) {
      final ra = _relevancia(a, q);
      final rb = _relevancia(b, q);
      if (ra != rb) return rb.compareTo(ra);
      return _calidad(b).compareTo(_calidad(a));
    });

    return validos;
  }

  /// Cuánto encaja un producto con lo que se ha escrito.
  ///
  /// Lo que empieza por el término va antes que lo que solo lo contiene:
  /// buscando "pechuga", "Pechuga de pollo" debe salir por delante de
  /// "Filetes de pechuga".
  static int _relevancia(FoodItem p, String q) {
    final nombre = normalizar(p.nombre);
    if (nombre.startsWith(q)) return 100;
    if (nombre.split(RegExp(r'[\s,\-]+')).any((w) => w.startsWith(q))) {
      return 60;
    }
    if (nombre.contains(q)) return 30;
    return 10; // solo coincide la marca
  }

  /// Cómo de fiable es una ficha. Open Food Facts es colaborativo y la
  /// calidad varía mucho: se prefieren las que traen los tres macros, el
  /// tamaño del envase y la marca.
  static int _calidad(FoodItem p) {
    var n = 0;
    if (p.proteina100 > 0) n++;
    if (p.carbos100 > 0) n++;
    if (p.grasa100 > 0) n++;
    if (p.gramosFormato != 100) n += 2;
    if ((p.marca ?? '').isNotEmpty) n += 2;
    if ((p.codigoBarras ?? '').isNotEmpty) n++;
    if (p.nombre.length < 30) n++;
    return n;
  }

  static String? _texto(dynamic v) {
    if (v == null) return null;

    // El servicio de busqueda nuevo devuelve algunos campos como lista donde
    // el punto de acceso antiguo devolvia una cadena. El caso que se dio fue
    // `brands`: sin este tratamiento, toString() sobre una lista de Dart
    // produce "[Hacendado]", con los corchetes incluidos, y asi se mostraba
    // en la ficha del producto.
    final s = (v is List ? v.join(', ') : v).toString().trim();
    return s.isEmpty ? null : s;
  }

  static double? _numero(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString().replaceAll(',', '.'));
  }

  static double _redondear(double v) => (v * 10).round() / 10;

  static String _acortar(String s) =>
      s.length <= 48 ? s : '${s.substring(0, 47)}…';

  /// "500 g", "1 L", "33 cl" -> gramos
  static int _gramosDe(String? cantidad) {
    if (cantidad == null) return 100;
    final t = cantidad.toLowerCase().replaceAll(',', '.');
    final m = RegExp(r'([\d.]+)\s*(kg|g|l|ml|cl)').firstMatch(t);
    if (m == null) return 100;

    final n = double.tryParse(m.group(1)!) ?? 100;
    return switch (m.group(2)) {
      'kg' => (n * 1000).round(),
      'l' => (n * 1000).round(),
      'cl' => (n * 10).round(),
      _ => n.round(), // g y ml
    };
  }

  static int _racionSugerida(int gramosEnvase) {
    if (gramosEnvase <= 0) return 100;
    if (gramosEnvase <= 60) return gramosEnvase; // barrita, yogur pequeño
    if (gramosEnvase <= 250) return (gramosEnvase / 2).round();
    return 100;
  }

  /// Traduce las etiquetas de Open Food Facts a nuestras categorías
  static String _categoria(Map<String, dynamic> p) {
    final tags = ((p['categories_tags'] as List<dynamic>?) ?? [])
        .map((e) => e.toString().toLowerCase())
        .join(' ');

    if (tags.contains('meat') ||
        tags.contains('fish') ||
        tags.contains('carne') ||
        tags.contains('pescado') ||
        tags.contains('egg') ||
        tags.contains('huevo') ||
        tags.contains('legum')) {
      return 'Proteína';
    }
    if (tags.contains('dairy') ||
        tags.contains('milk') ||
        tags.contains('yogurt') ||
        tags.contains('cheese') ||
        tags.contains('lacte') ||
        tags.contains('queso')) {
      return 'Lácteos';
    }
    if (tags.contains('fruit') || tags.contains('fruta')) return 'Fruta';
    if (tags.contains('vegetable') || tags.contains('verdura')) {
      return 'Verdura';
    }
    if (tags.contains('cereal') ||
        tags.contains('bread') ||
        tags.contains('pan') ||
        tags.contains('pasta') ||
        tags.contains('rice') ||
        tags.contains('arroz')) {
      return 'Hidratos';
    }
    if (tags.contains('oil') ||
        tags.contains('nut') ||
        tags.contains('aceite') ||
        tags.contains('fruto-seco')) {
      return 'Grasas';
    }
    return 'Otros';
  }
}
