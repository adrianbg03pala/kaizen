import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/models/nutrition.dart';
import '../../../core/models/user_preferences.dart';
import '../../../core/data/food_catalog.dart';
import '../../../core/providers/user_preferences_provider.dart';
import '../../../core/services/nutrition_service.dart';
import '../../../core/services/calorias_adaptativas.dart';
import '../../../core/services/resolucion_alimentos.dart';
import '../widgets/buscador_alimentos.dart';
import '../widgets/editor_receta.dart';
import '../widgets/dialogo_cantidad.dart';
import '../widgets/detalle_receta.dart';
import '../tabs/tab_diario.dart';
import '../tabs/tab_progreso.dart';
import '../tabs/tab_recetas.dart';
import '../tabs/tab_compra.dart';
import '../../../core/utils/numeros.dart';

class NutritionScreen extends ConsumerStatefulWidget {
  /// Qué hacer nada más abrirse, si se llega desde un acceso rápido de
  /// Inicio: 'registrar' abre el buscador y 'escanear' el lector de códigos.
  final String? accionInicial;

  /// Momento del día para el que se registra, cuando la acción es
  /// 'registrar'.
  final String? momentoInicial;

  const NutritionScreen({
    super.key,
    this.accionInicial,
    this.momentoInicial,
  });

  @override
  ConsumerState<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends ConsumerState<NutritionScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  bool _loading = true;

  DateTime _dia = DateTime.now();

  List<FoodLogEntry> _diario = [];
  List<ShoppingItem> _compra = [];
  List<FoodItem> _misAlimentos = [];
  List<({String foodId, String nombre, int gramos, int veces})> _recientes =
      [];
  int _agua = 0;
  List<WeightLog> _pesajes = [];
  AjusteCalorico? _ajuste;

  Despensa _despensa = const Despensa.vacia();
  List<Recipe> _misRecetas = [];
  List<String> _histRecetas = [];

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _cargar();
      if (mounted) await _accionDeEntrada();
    });
  }

  /// Ejecuta lo que pidió el acceso rápido desde el que se ha llegado.
  ///
  /// Se hace después de cargar los datos porque el buscador necesita los
  /// alimentos del usuario y sus recientes.
  Future<void> _accionDeEntrada() async {
    switch (widget.accionInicial) {
      case 'registrar':
        await _agregarAlimento(widget.momentoInicial ?? 'comida');
      case 'escanear':
        await _agregarAlimento(widget.momentoInicial ?? 'comida',
            conEscaner: true);
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    // Las diez consultas son independientes entre si, de modo que se
    // lanzan todas a la vez y despues se espera a cada una. En serie, esta
    // pantalla tardaba la suma de las diez en abrirse.
    final prefs = ref.read(userPreferencesProvider);

    final fDiario = NutritionService.getDay(user.uid, _dia);
    final fCompra = NutritionService.getShoppingList(user.uid);
    final fMios = NutritionService.misAlimentos(user.uid);
    final fRecientes = NutritionService.recientes(user.uid);
    final fAgua = NutritionService.getAgua(user.uid, _dia);
    final fPesajes = NutritionService.pesajes(user.uid);
    final fDespensa = NutritionService.getDespensa(user.uid);
    final fMisRecetas = NutritionService.misRecetas(user.uid);
    final fHistRecetas = NutritionService.historialRecetas(user.uid);
    final fIngesta =
        prefs == null ? null : NutritionService.ingestaPorDia(user.uid);

    final diario = await fDiario;
    final compra = await fCompra;
    final mios = await fMios;
    final recientes = await fRecientes;
    final agua = await fAgua;
    final pesajes = await fPesajes;
    final despensa = await fDespensa;
    final misRecetas = await fMisRecetas;
    final histRecetas = await fHistRecetas;
    ResolucionAlimentos.limpiarCache();

    AjusteCalorico? ajuste;
    if (prefs != null) {
      final ingesta = await fIngesta!;
      ajuste = CaloriasAdaptativas.analizar(
        ingestaPorDia: ingesta,
        pesajes: pesajes,
        objetivoActual: prefs.dailyCalories ?? 2200,
        objetivo: prefs.nutritionGoal ?? 'mantener',
      );
    }

    if (!mounted) return;
    setState(() {
      _diario = diario;
      _compra = compra;
      _misAlimentos = mios;
      _recientes = recientes;
      _agua = agua;
      _pesajes = pesajes;
      _ajuste = ajuste;
      _despensa = despensa;
      _misRecetas = misRecetas;
      _histRecetas = histRecetas;
      _loading = false;
    });
  }

  // ----------------------------------------------------------

  ObjetivosMacros _objetivos(UserPreferences? prefs) {
    return ObjetivosMacros.calcular(
      kcal: prefs?.dailyCalories ?? 2200,
      pesoKg: _pesajes.isNotEmpty ? _pesajes.last.kg : (prefs?.weightKg ?? 70),
      objetivo: prefs?.nutritionGoal ?? 'mantener',
    );
  }


  @override
  Widget build(BuildContext context) {
    final c = context.c;

    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nutrición'),
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: c.text,
          unselectedLabelColor: c.textMuted,
          indicatorColor: c.accent,
          indicatorWeight: 2.5,
          dividerColor: c.border,
          tabs: const [
            Tab(text: 'Diario'),
            Tab(text: 'Progreso'),
            Tab(text: 'Recetas'),
            Tab(text: 'Compra'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [TabDiario(
          dia: _dia,
          diario: _diario,
          agua: _agua,
          despensa: _despensa,
          misRecetas: _misRecetas,
          histRecetas: _histRecetas,
          objetivos: _objetivos(ref.watch(userPreferencesProvider)),
          onRefrescar: _cargar,
          onCambiarDia: (d) => setState(() => _dia = d),
          onSetAgua: _setAgua,
          onBorrarEntrada: _borrarEntrada,
          onEditarEntrada: _editarEntrada,
          onAgregarAlimento: _agregarAlimento,
          onCopiarDeAyer: _copiarDeAyer,
          onVerReceta: _verReceta,
          onIrARecetas: () => _tabs.animateTo(2),
        ), TabProgreso(
          prefs: ref.watch(userPreferencesProvider),
          pesajes: _pesajes,
          ajuste: _ajuste,
          onRefrescar: _cargar,
          onAnotarPeso: _anotarPeso,
          onAplicarAjuste: _aplicarAjuste,
          onVerDia: (fecha) {
            setState(() => _dia = fecha);
            _tabs.animateTo(0);
          },
        ), TabRecetas(
          misRecetas: _misRecetas,
          despensa: _despensa,
          onVerReceta: _verReceta,
          onEditarReceta: _editarReceta,
          onBorrarReceta: _borrarReceta,
          onCrearReceta: _crearReceta,
        ), TabCompra(
          compra: _compra,
          onAgregar: _agregarACompra,
          onVaciar: _vaciarCompra,
          onMarcarComprado: _marcarComprado,
          onQuitar: _quitarDeCompra,
        )],
      ),
    );
  }

  // ==========================================================
  //  DIARIO
  // ==========================================================
  Future<void> _setAgua(int vasos) async {
    setState(() => _agua = vasos.clamp(0, 30));
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await NutritionService.setAgua(user.uid, _dia, _agua);
    }
  }

  Future<void> _borrarEntrada(FoodLogEntry e) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final messenger = ScaffoldMessenger.of(context);
    await NutritionService.deleteEntry(user.uid, _dia, e.id);
    await _cargar();

    messenger.showSnackBar(
      SnackBar(
        content: Text('${e.nombre} eliminado'),
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () async {
            await NutritionService.restaurarEntrada(user.uid, e);
            _cargar();
          },
        ),
      ),
    );
  }

  /// Cambia la cantidad de algo que ya has registrado
  Future<void> _editarEntrada(FoodLogEntry e) async {
    final alimento = FoodCatalog.porId(e.foodId) ??
        _misAlimentos.where((f) => f.id == e.foodId).firstOrNull;

    if (alimento == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('No encontramos el alimento para recalcular')),
      );
      return;
    }

    final gramos = await showDialog<int>(
      context: context,
      builder: (_) => DialogoCantidad(food: alimento, inicial: e.gramos),
    );
    if (gramos == null || gramos == e.gramos) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    await NutritionService.editarCantidad(user.uid, e, alimento, gramos);
    _cargar();
  }

  Future<void> _agregarAlimento(String momento,
      {bool conEscaner = false}) async {
    final food = await showModalBottomSheet<FoodItem>(
      context: context,
      isScrollControlled: true,
      builder: (_) => BuscadorAlimentos(
        misAlimentos: _misAlimentos,
        recientes: _recientes,
        cadenaHabitual: ref.read(userPreferencesProvider)?.cadenaHabitual,
        abrirEscaner: conEscaner,
      ),
    );
    if (food == null || !mounted) return;

    final gramos = await showDialog<int>(
      context: context,
      builder: (_) => DialogoCantidad(food: food),
    );
    if (gramos == null || gramos <= 0) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // Los productos de fuera se guardan para tenerlos la próxima vez
    if (food.origen != 'catalogo') {
      await NutritionService.guardarAlimento(user.uid, food);
    }

    await NutritionService.addEntry(
      user.uid,
      FoodLogEntry.desde(food, gramos, momento, fecha: _dia),
    );
    _cargar();
  }

  Future<void> _copiarDeAyer() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final ayer = _dia.subtract(const Duration(days: 1));
    final n = await NutritionService.copiarDia(user.uid, ayer, _dia);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(n == 0
            ? 'No hay nada registrado ayer'
            : '$n comidas copiadas de ayer'),
      ),
    );
    if (n > 0) _cargar();
  }

  // ==========================================================
  //  PROGRESO
  // ==========================================================
  Future<void> _aplicarAjuste(AjusteCalorico a) async {
    final prefs = ref.read(userPreferencesProvider);
    if (prefs == null) return;

    await ref.read(userPreferencesProvider.notifier).savePreferences(
          prefs.copyWith(dailyCalories: a.objetivoNuevo),
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Objetivo actualizado a ${a.objetivoNuevo} kcal')),
    );
    _cargar();
  }

  Future<void> _anotarPeso() async {
    // Si aún no hay ningún pesaje, se propone el peso del perfil como punto
    // de partida en lugar de dejar el campo vacío.
    final delPerfil = ref.read(userPreferencesProvider)?.weightKg;
    final inicial = _pesajes.isNotEmpty
        ? _pesajes.last.kg
        : (delPerfil != null && delPerfil > 0 ? delPerfil : null);

    // Con coma, como el resto de la interfaz. Al confirmar se normaliza a
    // punto antes de parsear, de modo que vale escribir 80,5 o 80.5.
    final ctrl = TextEditingController(
      text: inicial != null ? Numeros.dec(inicial, 1) : '',
    );

    final kg = await showDialog<double>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('¿Cuánto pesas?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: ctrl,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(suffixText: 'kg'),
            ),
            const SizedBox(height: AppTheme.sm),
            Text('Mejor por la mañana, en ayunas y después del baño.',
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              final v =
                  double.tryParse(ctrl.text.replaceAll(',', '.'));
              if (v != null && v > 25 && v < 300) {
                Navigator.pop(dialogCtx, v);
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    ctrl.dispose();
    if (kg == null) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      await NutritionService.addPeso(user.uid, kg);
      await _cargar();
    } catch (e) {
      debugPrint('Error guardando el peso: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo guardar el peso: $e')),
      );
    }
  }

  // ==========================================================
  //  RECETAS
  // ==========================================================
  Future<void> _editarReceta(Recipe r) async {
    final editada = await Navigator.of(context).push<Recipe>(
      MaterialPageRoute(
        builder: (_) =>
            EditorReceta(misAlimentos: _misAlimentos, existente: r),
      ),
    );
    if (editada == null) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    await NutritionService.guardarReceta(user.uid, editada);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${editada.nombre} actualizada')),
    );
    _cargar();
  }

  Future<void> _borrarReceta(Recipe r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text('¿Borrar "${r.nombre}"?'),
        content: const Text('Solo se borra la receta, no lo que ya comiste.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogCtx, false),
              child: const Text('Cancelar')),
          TextButton(
              onPressed: () => Navigator.pop(dialogCtx, true),
              child: Text('Borrar',
                  style: TextStyle(color: context.c.error))),
        ],
      ),
    );
    if (ok != true) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    await NutritionService.borrarReceta(user.uid, r.id);
    _cargar();
  }

  Future<void> _crearReceta() async {
    final nueva = await Navigator.of(context).push<Recipe>(
      MaterialPageRoute(
        builder: (_) => EditorReceta(misAlimentos: _misAlimentos),
      ),
    );
    if (nueva == null) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    await NutritionService.guardarReceta(user.uid, nueva);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${nueva.nombre} guardada')),
    );
    _cargar();
  }

  void _verReceta(Recipe r) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        maxChildSize: 0.95,
        builder: (_, controller) => DetalleReceta(
          receta: r,
          controller: controller,
          despensa: _despensa,
          onRegistrar: (momento) => _registrarReceta(r, momento),
          onAgregarCompra: () => _agregarRecetaACompra(r),
          onAsignarProducto: _asignarProducto,
          cadenaHabitual: ref.read(userPreferencesProvider)?.cadenaHabitual,
        ),
      ),
    );
  }

  /// Asigna un producto real del usuario a un ingrediente genérico
  Future<void> _asignarProducto(String ingredienteId) async {
    final producto = await showModalBottomSheet<FoodItem>(
      context: context,
      isScrollControlled: true,
      builder: (_) => BuscadorAlimentos(
        misAlimentos: _misAlimentos,
        recientes: _recientes,
        cadenaHabitual: ref.read(userPreferencesProvider)?.cadenaHabitual,
      ),
    );
    if (producto == null) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await NutritionService.asignarDespensa(
        user.uid, ingredienteId, producto);
    ResolucionAlimentos.limpiarCache();
    if (!mounted) return;
    Navigator.pop(context); // cierra el detalle para refrescar
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Ahora usarás ${producto.nombreCompleto}')),
    );
    _cargar();
  }

  /// Apunta la receta entera en el diario de un toque.
  /// Usa los productos de tu despensa cuando los tengas asignados.
  Future<void> _registrarReceta(Recipe r, String momento) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // Si la receta sale para varias raciones, solo se registra una:
    // haces 6 muffins pero te comes uno.
    final entradas = <FoodLogEntry>[];
    for (final i in r.ingredientes) {
      final f = _despensa.resolver(i.foodId, FoodCatalog.porId(i.foodId));
      if (f == null) continue;
      final gramos = FoodCatalog.gramosPorRacion(r, i);
      entradas.add(FoodLogEntry.desde(f, gramos, momento, fecha: _dia));
    }
    if (entradas.isEmpty) return;

    await NutritionService.addEntries(user.uid, entradas);
    await NutritionService.registrarReceta(user.uid, r.id);

    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${r.nombre} añadido a $momento')),
    );
    _tabs.animateTo(0);
    _cargar();
  }

  Future<void> _agregarRecetaACompra(Recipe r) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final nuevos = NutritionService.generarCompraSemanal([r]);
    final fusionada = NutritionService.fusionar(_compra, nuevos);

    await NutritionService.saveShoppingList(user.uid, fusionada);
    if (!mounted) return;
    Navigator.pop(context);
    setState(() => _compra = fusionada);
    _tabs.animateTo(3);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Ingredientes de ${r.nombre} añadidos')),
    );
  }

  // ==========================================================
  //  COMPRA
  // ==========================================================
  Future<void> _guardarCompra() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await NutritionService.saveShoppingList(user.uid, _compra);
    }
  }

  Future<void> _marcarComprado(ShoppingItem item) async {
    setState(() => item.comprado = !item.comprado);
    await _guardarCompra();
  }

  Future<void> _quitarDeCompra(ShoppingItem item) async {
    setState(() => _compra.remove(item));
    await _guardarCompra();
  }

  Future<void> _vaciarCompra() async {
    setState(() => _compra = []);
    await _guardarCompra();
  }

  Future<void> _agregarACompra() async {
    final food = await showModalBottomSheet<FoodItem>(
      context: context,
      isScrollControlled: true,
      builder: (_) => BuscadorAlimentos(
        misAlimentos: _misAlimentos,
        recientes: _recientes,
        cadenaHabitual: ref.read(userPreferencesProvider)?.cadenaHabitual,
      ),
    );
    if (food == null) return;
    if (_compra.any((i) => i.foodId == food.id)) return;

    setState(() => _compra.add(ShoppingItem(
          foodId: food.id,
          nombre: food.nombre,
          formato: food.formato,
          gramosNecesarios: food.gramosFormato,
          envases: 1,
        )));
    await _guardarCompra();
  }
}
