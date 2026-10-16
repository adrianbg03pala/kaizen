import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/nutrition.dart';
import '../utils/fechas.dart';
import '../data/food_catalog.dart';
import 'package:flutter/foundation.dart';

class NutritionService {
  static final _db = FirebaseFirestore.instance;

  static CollectionReference<Map<String, dynamic>> _col(
          String uid, String nombre) =>
      _db.collection('users').doc(uid).collection(nombre);

  static String _dia(DateTime d) => Fechas.clave(d);

  // ==========================================================
  //  DIARIO DE COMIDAS
  // ==========================================================

  static Future<void> addEntry(String uid, FoodLogEntry entry) async {
    await _col(uid, 'food_log').add(entry.toFirestore());
    await _registrarReciente(uid, entry);
  }

  /// Añade varias entradas de golpe (una receta entera)
  static Future<void> addEntries(
      String uid, List<FoodLogEntry> entradas) async {
    if (entradas.isEmpty) return;
    final batch = _db.batch();
    for (final e in entradas) {
      batch.set(_col(uid, 'food_log').doc(), e.toFirestore());
    }
    await batch.commit();
    for (final e in entradas) {
      await _registrarReciente(uid, e);
    }
  }

  static Future<List<FoodLogEntry>> getDay(String uid, DateTime dia) async {
    try {
      final snap = await _col(uid, 'food_log')
          .where('dia', isEqualTo: _dia(dia))
          .get();
      final lista = snap.docs
          .map((d) => FoodLogEntry.fromFirestore(d.data(), d.id))
          .toList();
      lista.sort((a, b) => a.fecha.compareTo(b.fecha));
      return lista;
    } catch (e) {
      debugPrint('Error leyendo diario: $e');
      return [];
    }
  }

  static Future<void> deleteEntry(
      String uid, DateTime dia, String entryId) async {
    await _col(uid, 'food_log').doc(entryId).delete();
  }

  /// Cambia la cantidad de una comida ya registrada y recalcula sus macros
  static Future<void> editarCantidad(
    String uid,
    FoodLogEntry entrada,
    FoodItem alimento,
    int gramos,
  ) async {
    await _col(uid, 'food_log').doc(entrada.id).update({
      'gramos': gramos,
      'kcal': alimento.kcalPara(gramos),
      'proteina': alimento.proteinaPara(gramos),
      'carbos': alimento.carbosPara(gramos),
      'grasa': alimento.grasaPara(gramos),
    });
  }

  /// Vuelve a insertar una entrada borrada por error
  static Future<void> restaurarEntrada(
      String uid, FoodLogEntry entrada) async {
    await _col(uid, 'food_log').add(entrada.toFirestore());
  }

  /// Calorías registradas por día, para el motor adaptativo.
  ///
  /// Filtra por fecha en la propia consulta. Traerse el diario entero y
  /// descartar en Dart funciona igual, pero Firestore cobra por documento
  /// leído: con un año de uso serían miles de lecturas por pantalla.
  static Future<Map<String, int>> ingestaPorDia(String uid,
      {int dias = 30}) async {
    final resultado = <String, int>{};
    try {
      final desde = Fechas.clave(
          DateTime.now().subtract(Duration(days: dias)));
      final snap = await _col(uid, 'food_log')
          .where('dia', isGreaterThanOrEqualTo: desde)
          .get();
      for (final d in snap.docs) {
        final e = FoodLogEntry.fromFirestore(d.data(), d.id);
        resultado[e.dia] = (resultado[e.dia] ?? 0) + e.kcal;
      }
    } catch (e) {
      debugPrint('Error calculando ingesta: $e');
    }
    return resultado;
  }

  /// Todo lo comido en un rango, para el historial
  static Future<Map<String, List<FoodLogEntry>>> historial(String uid,
      {int dias = 14}) async {
    final resultado = <String, List<FoodLogEntry>>{};
    try {
      final desde = Fechas.clave(
          DateTime.now().subtract(Duration(days: dias)));
      final snap = await _col(uid, 'food_log')
          .where('dia', isGreaterThanOrEqualTo: desde)
          .get();
      for (final d in snap.docs) {
        final e = FoodLogEntry.fromFirestore(d.data(), d.id);
        resultado.putIfAbsent(e.dia, () => []).add(e);
      }
    } catch (e) {
      debugPrint('Error leyendo historial: $e');
    }
    return resultado;
  }

  /// Copia todas las comidas de un día a otro
  static Future<int> copiarDia(
    String uid,
    DateTime origen,
    DateTime destino, {
    String? soloMomento,
  }) async {
    var entradas = await getDay(uid, origen);
    if (soloMomento != null) {
      entradas = entradas.where((e) => e.momento == soloMomento).toList();
    }
    if (entradas.isEmpty) return 0;

    final copias = entradas
        .map((e) => FoodLogEntry(
              id: '',
              foodId: e.foodId,
              nombre: e.nombre,
              gramos: e.gramos,
              kcal: e.kcal,
              proteina: e.proteina,
              carbos: e.carbos,
              grasa: e.grasa,
              momento: e.momento,
              fecha: destino,
            ))
        .toList();

    await addEntries(uid, copias);
    return copias.length;
  }

  // ==========================================================
  //  ALIMENTOS: RECIENTES, FAVORITOS Y PROPIOS
  // ==========================================================

  static Future<void> _registrarReciente(
      String uid, FoodLogEntry entry) async {
    try {
      await _col(uid, 'food_recent').doc(entry.foodId).set({
        'foodId': entry.foodId,
        'nombre': entry.nombre,
        'gramos': entry.gramos,
        'ultimaVez': DateTime.now().toIso8601String(),
        'veces': FieldValue.increment(1),
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  /// Alimentos usados últimamente, los más frecuentes primero
  static Future<List<({String foodId, String nombre, int gramos, int veces})>>
      recientes(String uid, {int limite = 20}) async {
    try {
      final snap = await _col(uid, 'food_recent')
          .orderBy('veces', descending: true)
          .limit(limite)
          .get();
      return snap.docs.map((d) {
        final x = d.data();
        return (
          foodId: (x['foodId'] ?? d.id).toString(),
          nombre: (x['nombre'] ?? '').toString(),
          gramos: (x['gramos'] as num?)?.toInt() ?? 100,
          veces: (x['veces'] as num?)?.toInt() ?? 1,
        );
      }).toList();
    } catch (e) {
      return [];
    }
  }

  /// Guarda un alimento propio o uno de Open Food Facts que se ha usado,
  /// para poder encontrarlo sin conexión la próxima vez.
  static Future<void> guardarAlimento(String uid, FoodItem alimento) async {
    try {
      await _col(uid, 'food_items')
          .doc(alimento.id)
          .set(alimento.toFirestore());
    } catch (e) {
      debugPrint('Error guardando alimento: $e');
    }
  }

  /// Alimentos propios y escaneados del usuario
  static Future<List<FoodItem>> misAlimentos(String uid) async {
    try {
      final snap = await _col(uid, 'food_items').get();
      return snap.docs
          .map((d) => FoodItem.fromFirestore(d.data(), d.id))
          .toList();
    } catch (e) {
      return [];
    }
  }

  static Future<void> borrarAlimento(String uid, String foodId) async {
    await _col(uid, 'food_items').doc(foodId).delete();
  }

  // ==========================================================
  //  DESPENSA
  //  Qué producto real usa el usuario para cada ingrediente genérico
  // ==========================================================

  static Future<void> asignarDespensa(
      String uid, String ingrediente, FoodItem producto) async {
    await guardarAlimento(uid, producto);
    await _col(uid, 'despensa').doc(ingrediente).set({
      'ingrediente': ingrediente,
      'foodId': producto.id,
      'nombre': producto.nombreCompleto,
      'asignado': DateTime.now().toIso8601String(),
    });
  }

  static Future<void> quitarDeDespensa(
      String uid, String ingrediente) async {
    await _col(uid, 'despensa').doc(ingrediente).delete();
  }

  static Future<Despensa> getDespensa(String uid) async {
    try {
      final snap = await _col(uid, 'despensa').get();
      if (snap.docs.isEmpty) return const Despensa.vacia();

      final mios = await misAlimentos(uid);
      final porId = {for (final f in mios) f.id: f};

      final mapa = <String, FoodItem>{};
      for (final d in snap.docs) {
        final foodId = (d.data()['foodId'] ?? '').toString();
        final producto = porId[foodId];
        if (producto != null) mapa[d.id] = producto;
      }
      return Despensa(mapa);
    } catch (e) {
      debugPrint('Error leyendo despensa: $e');
      return const Despensa.vacia();
    }
  }

  // ==========================================================
  //  RECETAS PROPIAS
  // ==========================================================

  static Future<void> guardarReceta(String uid, Recipe r) async {
    await _col(uid, 'recetas')
        .doc(r.id.isEmpty ? null : r.id)
        .set(r.toFirestore());
  }

  static Future<List<Recipe>> misRecetas(String uid) async {
    try {
      final snap = await _col(uid, 'recetas').get();
      return snap.docs
          .map((d) => Recipe.fromFirestore(d.data(), d.id))
          .toList();
    } catch (e) {
      return [];
    }
  }

  static Future<void> borrarReceta(String uid, String id) async {
    await _col(uid, 'recetas').doc(id).delete();
  }

  /// Ids de recetas registradas, de la más reciente a la más antigua.
  /// Alimenta al recomendador.
  static Future<List<String>> historialRecetas(String uid,
      {int limite = 40}) async {
    try {
      final snap = await _col(uid, 'recipe_log')
          .orderBy('fecha', descending: true)
          .limit(limite)
          .get();
      return snap.docs
          .map((d) => (d.data()['recetaId'] ?? '').toString())
          .where((id) => id.isNotEmpty)
          .toList();
    } catch (e) {
      return [];
    }
  }

  static Future<void> registrarReceta(String uid, String recetaId) async {
    try {
      await _col(uid, 'recipe_log').add({
        'recetaId': recetaId,
        'fecha': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
  }

  // ==========================================================
  //  AGUA
  // ==========================================================

  static Future<int> getAgua(String uid, DateTime dia) async {
    try {
      final doc = await _col(uid, 'water_log').doc(_dia(dia)).get();
      return (doc.data()?['vasos'] as num?)?.toInt() ?? 0;
    } catch (e) {
      return 0;
    }
  }

  static Future<void> setAgua(String uid, DateTime dia, int vasos) async {
    await _col(uid, 'water_log')
        .doc(_dia(dia))
        .set({'vasos': vasos.clamp(0, 30), 'dia': _dia(dia)});
  }

  // ==========================================================
  //  PESO CORPORAL
  // ==========================================================

  static Future<void> addPeso(String uid, double kg,
      {DateTime? fecha}) async {
    final f = fecha ?? DateTime.now();
    // Un pesaje por día: se sobrescribe el del mismo día
    await _col(uid, 'weight_log')
        .doc(Fechas.clave(f))
        .set(WeightLog(id: '', kg: kg, fecha: f).toFirestore());
  }

  static Future<List<WeightLog>> pesajes(String uid, {int dias = 120}) async {
    try {
      final desde = Fechas.clave(
          DateTime.now().subtract(Duration(days: dias)));
      final snap = await _col(uid, 'weight_log')
          .where('dia', isGreaterThanOrEqualTo: desde)
          .get();
      final lista = snap.docs
          .map((d) => WeightLog.fromFirestore(d.data(), d.id))
          .toList();
      lista.sort((a, b) => a.fecha.compareTo(b.fecha));
      return lista;
    } catch (e) {
      debugPrint('Error leyendo pesajes: $e');
      return [];
    }
  }

  static Future<void> borrarPeso(String uid, String id) async {
    await _col(uid, 'weight_log').doc(id).delete();
  }

  // ==========================================================
  //  LISTA DE LA COMPRA SEMANAL
  // ==========================================================

  static Future<List<ShoppingItem>> getShoppingList(String uid) async {
    try {
      final doc = await _col(uid, 'shopping').doc('current').get();
      if (!doc.exists) return [];
      final items = (doc.data()?['items'] as List<dynamic>?) ?? [];
      return items
          .map((e) => ShoppingItem.fromFirestore(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('Error leyendo lista de la compra: $e');
      return [];
    }
  }

  static Future<void> saveShoppingList(
      String uid, List<ShoppingItem> items) async {
    await _col(uid, 'shopping').doc('current').set({
      'items': items.map((i) => i.toFirestore()).toList(),
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  /// Genera la compra de la semana a partir de unas recetas.
  ///
  /// Suma los gramos de cada ingrediente en todas las recetas y redondea
  /// al alza al número de envases, para que el aceite aparezca una sola
  /// vez aunque salga en cinco recetas.
  static List<ShoppingItem> generarCompraSemanal(
    List<Recipe> recetas, {
    int racionesPorReceta = 1,
  }) {
    final gramos = <String, int>{};
    for (final r in recetas) {
      for (final i in r.ingredientes) {
        gramos[i.foodId] =
            (gramos[i.foodId] ?? 0) + i.gramos * racionesPorReceta;
      }
    }
    return FoodCatalog.listaDeCompra(gramos);
  }

  /// Añade los ingredientes de una receta a la lista existente,
  /// sumando cantidades si ya estaba.
  static List<ShoppingItem> fusionar(
    List<ShoppingItem> actual,
    List<ShoppingItem> nuevos,
  ) {
    final porId = {for (final i in actual) i.foodId: i};

    for (final n in nuevos) {
      final previo = porId[n.foodId];
      if (previo == null) {
        porId[n.foodId] = n;
      } else {
        final gramos = previo.gramosNecesarios + n.gramosNecesarios;
        final alimento = FoodCatalog.porId(n.foodId);
        porId[n.foodId] = ShoppingItem(
          foodId: n.foodId,
          nombre: n.nombre,
          formato: n.formato,
          gramosNecesarios: gramos,
          envases: alimento == null
              ? previo.envases + n.envases
              : (alimento.envasesPara(gramos)).clamp(1, 99),
          comprado: previo.comprado,
        );
      }
    }

    final lista = porId.values.toList()
      ..sort((a, b) => a.nombre.compareTo(b.nombre));
    return lista;
  }

  // ==========================================================
  //  BORRAR TODO
  // ==========================================================
  static Future<void> deleteAll(String uid) async {
    for (final nombre in [
      'food_log',
      'food_recent',
      'food_items',
      'water_log',
      'weight_log',
      'despensa',
      'recetas',
      'recipe_log',
    ]) {
      try {
        final snap = await _col(uid, nombre).get();
        for (final doc in snap.docs) {
          await doc.reference.delete();
        }
      } catch (e) {
        debugPrint('Error borrando $nombre: $e');
      }
    }
    try {
      await _col(uid, 'shopping').doc('current').delete();
    } catch (_) {}
  }
}
