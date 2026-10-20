// Ficha de una receta: macros por racion, ingredientes con su estado en la
// despensa, pasos de preparacion y acciones de registro y compra.

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kaizen_ui.dart';
import '../../../core/models/nutrition.dart';
import '../../../core/data/food_catalog.dart';
import '../../../core/services/resolucion_alimentos.dart';

// ============================================================
//  DETALLE DE RECETA
// ============================================================
class DetalleReceta extends StatefulWidget {
  final Recipe receta;
  final ScrollController controller;
  final Despensa despensa;
  final void Function(String momento) onRegistrar;
  final VoidCallback onAgregarCompra;
  final void Function(String ingredienteId) onAsignarProducto;

  const DetalleReceta({
    super.key,
    required this.receta,
    required this.controller,
    required this.despensa,
    required this.onRegistrar,
    required this.onAgregarCompra,
    required this.onAsignarProducto,
    this.cadenaHabitual,
  });

  /// Cadena de supermercado del usuario, para resolver los genericos.
  final String? cadenaHabitual;

  @override
  State<DetalleReceta> createState() => _DetalleRecetaState();
}

class _DetalleRecetaState extends State<DetalleReceta> {
  /// Producto y procedencia de cada ingrediente, una vez resueltos.
  Map<String, AlimentoResuelto> _resueltos = {};
  bool _resolviendo = true;

  @override
  void initState() {
    super.initState();
    _resolver();
  }

  /// Busca el producto real que corresponde a cada ingrediente. Los que ya
  /// estan en la despensa se resuelven al momento; el resto puede requerir
  /// una consulta a Open Food Facts, que queda cacheada.
  Future<void> _resolver() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      final mapa = <String, AlimentoResuelto>{};
      for (final i in widget.receta.ingredientes) {
        final g = FoodCatalog.porId(i.foodId);
        if (g != null) {
          mapa[i.foodId] = AlimentoResuelto(g, OrigenValor.referencia);
        }
      }
      if (!mounted) return;
      setState(() {
        _resueltos = mapa;
        _resolviendo = false;
      });
      return;
    }

    final mapa = await ResolucionAlimentos.resolverVarios(
      uid: uid,
      ingredientes:
          widget.receta.ingredientes.map((i) => i.foodId).toList(),
      despensa: widget.despensa,
      cadena: widget.cadenaHabitual,
    );

    if (!mounted) return;
    setState(() {
      _resueltos = mapa;
      _resolviendo = false;
    });
  }

  FoodItem? _producto(String foodId) =>
      _resueltos[foodId]?.alimento ?? FoodCatalog.porId(foodId);

  OrigenValor _origen(String foodId) =>
      _resueltos[foodId]?.origen ?? OrigenValor.referencia;

  @override
  Widget build(BuildContext context) {
    final c = context.c;

    var kcal = 0;
    var prot = 0.0;
    var carb = 0.0;
    for (final i in widget.receta.ingredientes) {
      final f = _producto(i.foodId);
      if (f == null) continue;
      kcal += f.kcalPara(i.gramos);
      prot += f.proteinaPara(i.gramos);
      carb += f.carbosPara(i.gramos);
    }
    final n = widget.receta.raciones < 1 ? 1 : widget.receta.raciones;
    final macros =
        (kcal: (kcal / n).round(), proteina: prot / n, carbos: carb / n);

    return ListView(
      controller: widget.controller,
      padding: const EdgeInsets.all(AppTheme.lg),
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: c.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        const SizedBox(height: AppTheme.md),
        Text(widget.receta.nombre,
            style: Theme.of(context).textTheme.displaySmall),
        if (widget.receta.esParaCompartir) ...[
          const SizedBox(height: 4),
          Text(
            'Salen ${widget.receta.raciones} raciones · los valores son por ración',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
        const SizedBox(height: AppTheme.sm),
        Row(
          children: [
            Expanded(
                child: KStat(value: '${macros.kcal}', label: 'kcal')),
            const SizedBox(width: 6),
            Expanded(
                child: KStat(
                    value: '${macros.proteina.round()} g',
                    label: 'proteína')),
            const SizedBox(width: 6),
            Expanded(
                child: KStat(
                    value: '${macros.carbos.round()} g', label: 'hidratos')),
            const SizedBox(width: 6),
            Expanded(
                child: KStat(value: '${widget.receta.minutos}', label: 'minutos')),
          ],
        ),
        const SizedBox(height: AppTheme.lg),
        Row(
          children: [
            const Expanded(child: KSectionTitle('Ingredientes')),
            Padding(
              padding: const EdgeInsets.only(bottom: AppTheme.sm),
              child: Text('Toca para elegir tu marca',
                  style: Theme.of(context).textTheme.labelSmall),
            ),
          ],
        ),
        if (_resolviendo)
          Padding(
            padding: const EdgeInsets.only(bottom: AppTheme.xs),
            child: Row(
              children: [
                const SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: AppTheme.xs),
                Text('Buscando tus productos…',
                    style: Theme.of(context).textTheme.labelSmall),
              ],
            ),
          ),
        ...widget.receta.ingredientes.map((i) {
          final generico = FoodCatalog.porId(i.foodId);
          final f = _producto(i.foodId);
          if (f == null) return const SizedBox.shrink();
          final origen = _origen(i.foodId);
          final propio = origen.esProductoReal;

          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: InkWell(
              onTap: () => widget.onAsignarProducto(i.foodId),
              borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Icon(
                      propio ? Icons.inventory_2 : Icons.circle,
                      size: propio ? 14 : 5,
                      color: propio ? c.accent : c.textMuted,
                    ),
                    const SizedBox(width: AppTheme.xs),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            propio ? f.nombreCompleto : f.nombre,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                          Text(
                            propio && generico != null
                                ? '${origen.etiqueta} · ${generico.nombre}'
                                : origen.etiqueta,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: propio ? c.accent : c.textMuted,
                                ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      widget.receta.esParaCompartir
                          ? '${i.gramos} g'
                          : '${i.gramos} g',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: AppTheme.lg),
        const KSectionTitle('Preparación'),
        ...widget.receta.pasos.asMap().entries.map((e) => Padding(
              padding: const EdgeInsets.only(bottom: AppTheme.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                        color: c.accentSoft, shape: BoxShape.circle),
                    child: Center(
                      child: Text('${e.key + 1}',
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(color: c.onAccentSoft)),
                    ),
                  ),
                  const SizedBox(width: AppTheme.sm),
                  Expanded(
                      child: Text(e.value,
                          style: Theme.of(context).textTheme.bodyLarge)),
                ],
              ),
            )),
        const SizedBox(height: AppTheme.lg),
        ElevatedButton.icon(
          onPressed: () => widget.onRegistrar(widget.receta.momento),
          icon: const Icon(Icons.restaurant, size: 19),
          label: Text(widget.receta.esParaCompartir
              ? 'Me he comido una ración'
              : 'Me lo he comido · ${widget.receta.momento}'),
        ),
        const SizedBox(height: AppTheme.xs),
        OutlinedButton.icon(
          onPressed: widget.onAgregarCompra,
          icon: const Icon(Icons.add_shopping_cart, size: 19),
          label: const Text('Añadir a la compra'),
        ),
        const SizedBox(height: AppTheme.md),
      ],
    );
  }
}
