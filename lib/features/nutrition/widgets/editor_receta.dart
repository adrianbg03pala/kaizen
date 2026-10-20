import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kaizen_ui.dart';
import '../../../core/models/nutrition.dart';
import '../../../core/data/food_catalog.dart';
import 'buscador_alimentos.dart';

/// Crea una receta propia con productos del catálogo o escaneados.
class EditorReceta extends StatefulWidget {
  final List<FoodItem> misAlimentos;
  final Recipe? existente;

  const EditorReceta({
    super.key,
    this.misAlimentos = const [],
    this.existente,
  });

  @override
  State<EditorReceta> createState() => _EditorRecetaState();
}

class _Linea {
  final FoodItem alimento;
  int gramos;

  /// El controlador vive con la línea, no se recrea en cada build:
  /// si se creara dentro de build, el cursor saltaría al principio
  /// cada vez que el usuario escribe un dígito.
  final TextEditingController ctrl;

  _Linea(this.alimento, this.gramos)
      : ctrl = TextEditingController(text: '$gramos');

  void dispose() => ctrl.dispose();
}

class _EditorRecetaState extends State<EditorReceta> {
  final _nombre = TextEditingController();
  final _minutos = TextEditingController(text: '15');
  final _raciones = TextEditingController(text: '1');
  final _paso = TextEditingController();

  String _momento = 'comida';
  final List<_Linea> _ingredientes = [];
  final List<String> _pasos = [];

  @override
  void initState() {
    super.initState();
    final e = widget.existente;
    if (e != null) {
      _nombre.text = e.nombre;
      _minutos.text = '${e.minutos}';
      _raciones.text = '${e.raciones}';
      _momento = e.momento;
      _pasos.addAll(e.pasos);
      for (final i in e.ingredientes) {
        final f = FoodCatalog.porId(i.foodId) ??
            widget.misAlimentos
                .where((a) => a.id == i.foodId)
                .cast<FoodItem?>()
                .firstWhere((a) => true, orElse: () => null);
        if (f != null) _ingredientes.add(_Linea(f, i.gramos));
      }
    }
  }

  @override
  void dispose() {
    _nombre.dispose();
    _minutos.dispose();
    _raciones.dispose();
    _paso.dispose();
    for (final l in _ingredientes) {
      l.dispose();
    }
    super.dispose();
  }

  // ----------------------------------------------------------
  bool get _valido =>
      _nombre.text.trim().isNotEmpty && _ingredientes.isNotEmpty;

  /// Raciones que salen. Los ingredientes son del total, así que los
  /// macros se muestran divididos entre estas.
  int get _nRaciones {
    final n = int.tryParse(_raciones.text) ?? 1;
    return n < 1 ? 1 : n;
  }

  int get _kcal =>
      (_ingredientes.fold<int>(
                  0, (s, l) => s + l.alimento.kcalPara(l.gramos)) /
              _nRaciones)
          .round();
  double get _prot =>
      _ingredientes.fold<double>(
          0, (s, l) => s + l.alimento.proteinaPara(l.gramos)) /
      _nRaciones;
  double get _carb =>
      _ingredientes.fold<double>(
          0, (s, l) => s + l.alimento.carbosPara(l.gramos)) /
      _nRaciones;
  double get _gras =>
      _ingredientes.fold<double>(
          0, (s, l) => s + l.alimento.grasaPara(l.gramos)) /
      _nRaciones;
  /// Etiquetas deducidas de la propia receta
  List<String> get _etiquetas {
    final t = <String>[];
    final minutos = int.tryParse(_minutos.text) ?? 15;

    if (_kcal > 0 && _prot * 4 / _kcal >= 0.30) t.add('alto_proteina');
    if (minutos <= 12) t.add('rapido');
    if (_kcal > 0 && _kcal < 350) t.add('ligera');

    const carnes = ['Proteína'];
    final tieneAnimal = _ingredientes.any((l) =>
        carnes.contains(l.alimento.categoria) &&
        !['lentejas', 'garbanzos', 'alubias', 'tofu']
            .contains(l.alimento.id));
    if (!tieneAnimal) t.add('vegetariano');

    return t;
  }

  /// Nombre de la etiqueta tal como se muestra al usuario.
  ///
  /// Las etiquetas se guardan como identificadores sin tildes y con guion
  /// bajo, porque es lo que se filtra y se compara. Sin esta traduccion, la
  /// ficha de la receta mostraba «alto proteina» o «vegetariano» en lugar de
  /// lo que se lee en el listado, que son «Alta en proteína» y «Vegetariana».
  static String _nombreEtiqueta(String id) => const {
        'alto_proteina': 'Alta en proteína',
        'rapido': 'Rápida',
        'ligera': 'Ligera',
        'vegetariano': 'Vegetariana',
        'dulce_sano': 'Capricho sano',
      }[id] ??
      id.replaceAll('_', ' ');

  // ----------------------------------------------------------
  Future<void> _anadirIngrediente() async {
    final food = await showModalBottomSheet<FoodItem>(
      context: context,
      isScrollControlled: true,
      builder: (_) => BuscadorAlimentos(misAlimentos: widget.misAlimentos),
    );
    if (food == null) return;
    setState(() => _ingredientes.add(_Linea(food, food.racionG)));
  }

  void _anadirPaso() {
    final t = _paso.text.trim();
    if (t.isEmpty) return;
    setState(() {
      _pasos.add(t);
      _paso.clear();
    });
  }

  void _guardar() {
    final receta = Recipe(
      id: widget.existente?.id ??
          'mia_${DateTime.now().millisecondsSinceEpoch}',
      nombre: _nombre.text.trim(),
      momento: _momento,
      minutos: int.tryParse(_minutos.text) ?? 15,
      ingredientes: _ingredientes
          .map((l) => RecipeIngredient(l.alimento.id, l.gramos))
          .toList(),
      pasos: _pasos,
      etiquetas: _etiquetas,
      raciones: _nRaciones,
      propia: true,
    );
    Navigator.pop(context, receta);
  }

  // ----------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final c = context.c;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existente == null
            ? 'Nueva receta'
            : 'Editar receta'),
        actions: [
          TextButton(
            onPressed: _valido ? _guardar : null,
            child: const Text('Guardar'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
            AppTheme.lg, AppTheme.md, AppTheme.lg, AppTheme.xxl),
        children: [
          TextField(
            controller: _nombre,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Nombre',
              hintText: 'Mi túper del lunes',
            ),
          ),
          const SizedBox(height: AppTheme.sm),
          Row(
            children: [
              // Los tres campos comparten fila. Con el reparto anterior, de
              // 2 a 1 y 1, los rotulos «Tiempo» y «Raciones» no cabian y se
              // mostraban cortados como «Tiem...» y «Racio...».
              Expanded(
                flex: 4,
                child: DropdownButtonFormField<String>(
                  initialValue: _momento,
                  decoration: const InputDecoration(labelText: 'Momento'),
                  items: const [
                    DropdownMenuItem(
                        value: 'desayuno', child: Text('Desayuno')),
                    DropdownMenuItem(value: 'comida', child: Text('Comida')),
                    DropdownMenuItem(value: 'cena', child: Text('Cena')),
                    DropdownMenuItem(value: 'snack', child: Text('Snack')),
                  ],
                  onChanged: (v) => setState(() => _momento = v ?? 'comida'),
                ),
              ),
              const SizedBox(width: AppTheme.sm),
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _minutos,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                      labelText: 'Tiempo', suffixText: 'min'),
                ),
              ),
              const SizedBox(width: AppTheme.sm),
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _raciones,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration:
                      const InputDecoration(labelText: 'Raciones'),
                ),
              ),
            ],
          ),
          if (_nRaciones > 1)
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 4),
              child: Text(
                'Los ingredientes son del total. Los valores de abajo son '
                'por ración.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),

          // ---- Resumen ----
          if (_ingredientes.isNotEmpty) ...[
            const SizedBox(height: AppTheme.md),
            KFeatureCard(
              padding: const EdgeInsets.all(AppTheme.md),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                          child: KStat(
                              value: '$_kcal', label: 'kcal', onDark: true)),
                      const SizedBox(width: 6),
                      Expanded(
                          child: KStat(
                              value: '${_prot.round()} g',
                              label: 'proteína',
                              onDark: true)),
                      const SizedBox(width: 6),
                      Expanded(
                          child: KStat(
                              value: '${_carb.round()} g',
                              label: 'hidratos',
                              onDark: true)),
                      const SizedBox(width: 6),
                      Expanded(
                          child: KStat(
                              value: '${_gras.round()} g',
                              label: 'grasas',
                              onDark: true)),
                    ],
                  ),
                  if (_etiquetas.isNotEmpty) ...[
                    const SizedBox(height: AppTheme.sm),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _etiquetas
                          .map((e) => KBadge(_nombreEtiqueta(e)))
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
          ],

          // ---- Ingredientes ----
          const SizedBox(height: AppTheme.lg),
          const KSectionTitle('Ingredientes'),
          if (_ingredientes.isEmpty)
            Text('Añade al menos uno para poder guardar.',
                style: Theme.of(context).textTheme.bodySmall)
          else
            ...List.generate(_ingredientes.length, (i) {
              final l = _ingredientes[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: KCard(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.sm, vertical: AppTheme.xs),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l.alimento.nombre,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style:
                                    Theme.of(context).textTheme.titleSmall),
                            Text(
                              '${l.alimento.kcalPara(l.gramos)} kcal',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 64,
                        height: 38,
                        child: TextField(
                          controller: l.ctrl,
                          textAlign: TextAlign.center,
                          keyboardType: TextInputType.number,
                          onChanged: (v) => setState(
                              () => l.gramos = int.tryParse(v) ?? l.gramos),
                          decoration: const InputDecoration(
                            suffixText: 'g',
                            isDense: true,
                            contentPadding:
                                EdgeInsets.symmetric(horizontal: 6),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => setState(() {
                          _ingredientes.removeAt(i).dispose();
                        }),
                        icon: Icon(Icons.close, size: 18, color: c.textMuted),
                      ),
                    ],
                  ),
                ),
              );
            }),
          const SizedBox(height: AppTheme.xs),
          OutlinedButton.icon(
            onPressed: _anadirIngrediente,
            icon: const Icon(Icons.add, size: 19),
            label: const Text('Añadir ingrediente'),
          ),

          // ---- Pasos ----
          const SizedBox(height: AppTheme.lg),
          const KSectionTitle('Preparación'),
          ...List.generate(_pasos.length, (i) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                        color: c.accentSoft, shape: BoxShape.circle),
                    child: Center(
                      child: Text('${i + 1}',
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(color: c.onAccentSoft)),
                    ),
                  ),
                  const SizedBox(width: AppTheme.sm),
                  Expanded(
                      child: Text(_pasos[i],
                          style: Theme.of(context).textTheme.bodyLarge)),
                  GestureDetector(
                    onTap: () => setState(() => _pasos.removeAt(i)),
                    child: Icon(Icons.close, size: 17, color: c.textMuted),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: AppTheme.xs),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _paso,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _anadirPaso(),
                  decoration: const InputDecoration(
                      hintText: 'Escribe un paso y pulsa +'),
                ),
              ),
              const SizedBox(width: AppTheme.xs),
              GestureDetector(
                onTap: _anadirPaso,
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: c.surfaceAlt,
                    borderRadius:
                        BorderRadius.circular(AppTheme.radiusMedium),
                    border: Border.all(color: c.border),
                  ),
                  child: Icon(Icons.add, color: c.text),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
