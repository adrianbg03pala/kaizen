import 'dart:async';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kaizen_ui.dart';
import '../../../core/models/nutrition.dart';
import '../../../core/data/food_catalog.dart';
import '../../../core/services/open_food_facts_service.dart';
import '../../../core/services/resolucion_alimentos.dart';

/// Hoja de búsqueda de alimentos.
///
/// Combina tres fuentes: los recientes del usuario, el catálogo local
/// y Open Food Facts. Permite además escanear un código de barras.
class BuscadorAlimentos extends StatefulWidget {
  final List<FoodItem> misAlimentos;
  final List<({String foodId, String nombre, int gramos, int veces})>
      recientes;

  /// Cadena de supermercado del usuario. Se ofrece como primer filtro.
  final String? cadenaHabitual;

  /// Abre el lector de códigos nada más mostrarse, sin pasar por el
  /// buscador. Lo usa el acceso directo de Escanear de la pantalla de
  /// inicio.
  final bool abrirEscaner;

  const BuscadorAlimentos({
    super.key,
    this.misAlimentos = const [],
    this.recientes = const [],
    this.cadenaHabitual,
    this.abrirEscaner = false,
  });

  @override
  State<BuscadorAlimentos> createState() => _BuscadorAlimentosState();
}

class _BuscadorAlimentosState extends State<BuscadorAlimentos> {
  final _ctrl = TextEditingController();
  Timer? _debounce;

  String _texto = '';
  bool _buscandoOnline = false;
  bool _falloConexion = false;
  List<FoodItem> _resultadosOnline = [];

  /// Marca por la que se filtra, o null para buscar en todas.
  String? _filtroCadena;

  /// Cadenas del filtro. La del usuario va primero, luego "Todos" y
  /// después el resto.
  List<String?> get _cadenasOrdenadas {
    final propia = widget.cadenaHabitual;
    final resto = ResolucionAlimentos.cadenas.keys
        .where((c) => c != propia)
        .toList();
    return [if (propia != null) propia, null, ...resto];
  }

  @override
  void initState() {
    super.initState();
    _filtroCadena = widget.cadenaHabitual;
    if (widget.abrirEscaner) {
      // El lector necesita el árbol montado para poder navegar.
      WidgetsBinding.instance.addPostFrameCallback((_) => _escanear());
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  void _alEscribir(String v) {
    setState(() => _texto = v);
    _debounce?.cancel();
    if (v.trim().length < 2) {
      setState(() => _resultadosOnline = []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 400), _buscarOnline);
  }

  Future<void> _buscarOnline() async {
    setState(() {
      _buscandoOnline = true;
      _falloConexion = false;
    });
    final marca = _filtroCadena == null
        ? null
        : ResolucionAlimentos.cadenas[_filtroCadena];
    final crudos =
        await OpenFoodFactsService.buscar(_texto, marca: marca);
    // Se filtra y ordena aquí, no en la resolución de recetas: en una
    // búsqueda escrita a mano lo que importa es la relevancia respecto a lo
    // tecleado, no parecerse a un ingrediente genérico.
    final r = OpenFoodFactsService.pertinentes(crudos, _texto);
    if (!mounted) return;
    setState(() {
      _resultadosOnline = r;
      _buscandoOnline = false;
      // Sin resultados y sin haber podido conectar: avisamos en vez de
      // dejar al usuario pensando que el producto no existe.
      _falloConexion = r.isEmpty && !OpenFoodFactsService.ultimaConsultaOk;
    });
  }

  Future<void> _escanear() async {
    final codigo = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const _PantallaEscaner()),
    );
    if (codigo == null || !mounted) return;

    setState(() => _buscandoOnline = true);
    final producto = await OpenFoodFactsService.porCodigoBarras(codigo);
    if (!mounted) return;
    setState(() => _buscandoOnline = false);

    if (producto == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No encontramos el producto $codigo'),
          action: SnackBarAction(
            label: 'Crearlo',
            onPressed: () => _crearAlimento(codigoBarras: codigo),
          ),
        ),
      );
      return;
    }
    Navigator.pop(context, producto);
  }

  Future<void> _crearAlimento({String? codigoBarras}) async {
    final nuevo = await showDialog<FoodItem>(
      context: context,
      builder: (_) => _DialogoNuevoAlimento(codigoBarras: codigoBarras),
    );
    if (nuevo != null && mounted) Navigator.pop(context, nuevo);
  }

  // ----------------------------------------------------------
  /// Productos del propio usuario: los que ha escaneado o dado de alta.
  ///
  /// El catalogo generico de la aplicacion no aparece en la busqueda: sirve
  /// de base para las recetas y la despensa, pero para registrar comida se
  /// usan productos reales de Open Food Facts.
  List<FoodItem> get _locales {
    var lista = [...widget.misAlimentos];
    if (_texto.trim().isNotEmpty) {
      final t = _texto.toLowerCase().trim();
      lista = lista
          .where((f) =>
              f.nombre.toLowerCase().contains(t) ||
              (f.marca?.toLowerCase().contains(t) ?? false))
          .toList();
    }
    return lista;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final locales = _locales;
    final sinTexto = _texto.trim().isEmpty;

    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.85,
        child: Column(
          children: [
            const SizedBox(height: AppTheme.sm),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: c.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // ---- Buscador + escáner ----
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppTheme.md, AppTheme.md, AppTheme.md, AppTheme.xs),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      onChanged: _alEscribir,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: 'Buscar alimento, marca o producto',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _texto.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.close, size: 19),
                                onPressed: () {
                                  _ctrl.clear();
                                  _alEscribir('');
                                },
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTheme.xs),
                    GestureDetector(
                      onTap: _escanear,
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: c.accent,
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusMedium),
                        ),
                        child: Icon(Icons.qr_code_scanner,
                            color: c.onAccent, size: 24),
                      ),
                    ),
                ],
              ),
            ),

            // ---- Filtro por supermercado ----
            // Solo tiene sentido cuando hay una búsqueda en marcha.
            if (_texto.trim().length >= 2)
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.md),
                  children: [
                    for (final cadena in _cadenasOrdenadas)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(cadena == null
                              ? 'Todos'
                              : ResolucionAlimentos.nombres[cadena] ?? cadena),
                          selected: _filtroCadena == cadena,
                          onSelected: (_) {
                            setState(() => _filtroCadena = cadena);
                            _buscarOnline();
                          },
                        ),
                      ),
                  ],
                ),
              ),

            // ---- Resultados ----
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                    AppTheme.md, AppTheme.xs, AppTheme.md, AppTheme.lg),
                children: [
                  // Recientes
                  if (sinTexto && widget.recientes.isNotEmpty) ...[
                    const KSectionTitle('Lo que sueles comer'),
                    ...widget.recientes.take(6).map(_filaReciente),
                    const SizedBox(height: AppTheme.md),
                  ],

                  // Catálogo local
                  if (locales.isNotEmpty) ...[
                    const KSectionTitle('Tus productos'),
                    ...locales.take(sinTexto ? 40 : 12).map(_fila),
                  ],

                  // Open Food Facts
                  if (_texto.trim().length >= 2) ...[
                    const SizedBox(height: AppTheme.md),
                    Row(
                      children: [
                        Expanded(
                          child: KSectionTitle(
                              'Resultados'
                              '${_resultadosOnline.isEmpty ? "" : " (${_resultadosOnline.length})"}'),
                        ),
                        if (_buscandoOnline)
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                      ],
                    ),
                    if (_buscandoOnline && _resultadosOnline.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(AppTheme.md),
                        child: Text('Buscando en Open Food Facts…',
                            style:
                                Theme.of(context).textTheme.bodySmall),
                      )
                    else if (_falloConexion)
                      Container(
                        margin: const EdgeInsets.only(top: AppTheme.xs),
                        padding: const EdgeInsets.all(AppTheme.sm),
                        decoration: BoxDecoration(
                          color: c.surfaceAlt,
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusMedium),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.wifi_off,
                                size: 18, color: c.textSecondary),
                            const SizedBox(width: AppTheme.xs),
                            Expanded(
                              child: Text(
                                'Sin conexión. Solo puedes buscar entre tus '
                                'alimentos guardados.',
                                style:
                                    Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                            TextButton(
                              onPressed: _buscarOnline,
                              child: const Text('Reintentar'),
                            ),
                          ],
                        ),
                      )
                    else if (_resultadosOnline.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(AppTheme.md),
                        child: Text(
                          'Sin resultados. Puedes escanear el código de '
                          'barras o crear el alimento a mano.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      )
                    else
                      ..._resultadosOnline.map(_fila),
                  ],

                  // Crear a mano
                  const SizedBox(height: AppTheme.md),
                  OutlinedButton.icon(
                    onPressed: () => _crearAlimento(),
                    icon: const Icon(Icons.add, size: 19),
                    label: const Text('Crear alimento propio'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filaReciente(
      ({String foodId, String nombre, int gramos, int veces}) r) {
    final alimento = FoodCatalog.porId(r.foodId) ??
        widget.misAlimentos
            .where((f) => f.id == r.foodId)
            .cast<FoodItem?>()
            .firstWhere((f) => true, orElse: () => null);
    if (alimento == null) return const SizedBox.shrink();
    return _fila(alimento, sufijo: '${r.veces}×');
  }

  Widget _fila(FoodItem f, {String? sufijo}) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: KCard(
        padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.sm, vertical: AppTheme.sm),
        onTap: () => Navigator.pop(context, f),
        child: Row(
          children: [
            if (f.origen == 'openfoodfacts')
              Container(
                width: 30,
                height: 30,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: c.surfaceAlt,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(Icons.qr_code, size: 16, color: c.textSecondary),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    f.nombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Text(
                    [
                      if (f.marca != null) f.marca!,
                      '${f.kcal100} kcal',
                      '${f.proteina100.toStringAsFixed(0)} g prot',
                      if (f.formato.isNotEmpty) f.formato,
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            if (sufijo != null)
              Text(sufijo, style: Theme.of(context).textTheme.labelMedium),
          ],
        ),
      ),
    );
  }
}

// ============================================================
//  ESCÁNER DE CÓDIGO DE BARRAS
// ============================================================
class _PantallaEscaner extends StatefulWidget {
  const _PantallaEscaner();

  @override
  State<_PantallaEscaner> createState() => _PantallaEscanerState();
}

class _PantallaEscanerState extends State<_PantallaEscaner> {
  final _controlador = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: const [
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.upcA,
      BarcodeFormat.upcE,
    ],
  );
  bool _yaDetectado = false;

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  void _alDetectar(BarcodeCapture captura) {
    if (_yaDetectado) return;
    final codigo = captura.barcodes
        .map((b) => b.rawValue)
        .whereType<String>()
        .where((v) => v.trim().isNotEmpty)
        .firstOrNull;
    if (codigo == null) return;

    _yaDetectado = true;
    Navigator.pop(context, codigo);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Escanear producto'),
        actions: [
          IconButton(
            onPressed: () => _controlador.toggleTorch(),
            icon: const Icon(Icons.flashlight_on_outlined),
          ),
        ],
      ),
      body: Stack(
        alignment: Alignment.center,
        children: [
          MobileScanner(controller: _controlador, onDetect: _alDetectar),
          // Marco guía
          Container(
            width: 270,
            height: 160,
            decoration: BoxDecoration(
              border: Border.all(color: AppTheme.lime, width: 3),
              borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
            ),
          ),
          Positioned(
            bottom: 70,
            left: AppTheme.lg,
            right: AppTheme.lg,
            child: Text(
              'Apunta al código de barras del producto',
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
//  CREAR ALIMENTO PROPIO
// ============================================================
class _DialogoNuevoAlimento extends StatefulWidget {
  final String? codigoBarras;
  const _DialogoNuevoAlimento({this.codigoBarras});

  @override
  State<_DialogoNuevoAlimento> createState() => _DialogoNuevoAlimentoState();
}

class _DialogoNuevoAlimentoState extends State<_DialogoNuevoAlimento> {
  final _nombre = TextEditingController();
  final _kcal = TextEditingController();
  final _prot = TextEditingController();
  final _carb = TextEditingController();
  final _grasa = TextEditingController();

  @override
  void dispose() {
    for (final c in [_nombre, _kcal, _prot, _carb, _grasa]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _valido =>
      _nombre.text.trim().isNotEmpty &&
      (int.tryParse(_kcal.text) ?? 0) > 0;

  double _num(TextEditingController c) =>
      double.tryParse(c.text.replaceAll(',', '.')) ?? 0;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nuevo alimento'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Valores por cada 100 gramos',
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: AppTheme.md),
            TextField(
              controller: _nombre,
              autofocus: true,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(labelText: 'Nombre'),
            ),
            const SizedBox(height: AppTheme.sm),
            TextField(
              controller: _kcal,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                  labelText: 'Calorías', suffixText: 'kcal'),
            ),
            const SizedBox(height: AppTheme.sm),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _prot,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Prot.', suffixText: 'g'),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: TextField(
                    controller: _carb,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Hidr.', suffixText: 'g'),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: TextField(
                    controller: _grasa,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Gras.', suffixText: 'g'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: !_valido
              ? null
              : () {
                  final id = widget.codigoBarras != null
                      ? 'off_${widget.codigoBarras}'
                      : 'mio_${DateTime.now().millisecondsSinceEpoch}';
                  Navigator.pop(
                    context,
                    FoodItem(
                      id: id,
                      nombre: _nombre.text.trim(),
                      categoria: 'Otros',
                      kcal100: int.parse(_kcal.text),
                      proteina100: _num(_prot),
                      carbos100: _num(_carb),
                      grasa100: _num(_grasa),
                      formato: '100 g',
                      gramosFormato: 100,
                      codigoBarras: widget.codigoBarras,
                      origen: 'usuario',
                    ),
                  );
                },
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
