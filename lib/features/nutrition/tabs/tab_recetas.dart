// Pestana de recetas: catalogo propio y de la aplicacion, con buscador y
// filtros por etiqueta. El estado de los filtros vive aqui porque solo
// afecta a esta vista.

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kaizen_ui.dart';
import '../../../core/models/nutrition.dart';
import '../../../core/data/food_catalog.dart';

class TabRecetas extends StatefulWidget {
  final List<Recipe> misRecetas;
  final Despensa despensa;
  final void Function(Recipe) onVerReceta;
  final void Function(Recipe) onEditarReceta;
  final void Function(Recipe) onBorrarReceta;
  final VoidCallback onCrearReceta;

  const TabRecetas({
    super.key,
    required this.misRecetas,
    required this.despensa,
    required this.onVerReceta,
    required this.onEditarReceta,
    required this.onBorrarReceta,
    required this.onCrearReceta,
  });

  @override
  State<TabRecetas> createState() => _TabRecetasState();
}

class _TabRecetasState extends State<TabRecetas> {
  String? _filtroEtiqueta;
  String _buscaReceta = '';

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final todas = [...FoodCatalog.recetas, ...widget.misRecetas];

    var filtradas = todas;
    if (_filtroEtiqueta != null) {
      filtradas = filtradas
          .where((r) => r.etiquetas.contains(_filtroEtiqueta))
          .toList();
    }
    if (_buscaReceta.trim().isNotEmpty) {
      final t = _buscaReceta.toLowerCase().trim();
      filtradas =
          filtradas.where((r) => r.nombre.toLowerCase().contains(t)).toList();
    }

    const nombresEtiqueta = {
      'vegetariano': 'Vegetariana',
      'alto_proteina': 'Alta en proteína',
      'rapido': 'Rápida',
      'ligera': 'Ligera',
      'dulce_sano': 'Capricho sano',
    };

    return Column(
      children: [
        // ---- Buscador y filtros ----
        Padding(
          padding: const EdgeInsets.fromLTRB(
              AppTheme.lg, AppTheme.md, AppTheme.lg, AppTheme.xs),
          child: TextField(
            onChanged: (v) => setState(() => _buscaReceta = v),
            decoration: const InputDecoration(
              hintText: 'Buscar receta',
              prefixIcon: Icon(Icons.search),
            ),
          ),
        ),
        SizedBox(
          height: 42,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.lg),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text('Todas (${todas.length})'),
                  selected: _filtroEtiqueta == null,
                  onSelected: (_) => setState(() => _filtroEtiqueta = null),
                ),
              ),
              ...FoodCatalog.etiquetas.map((e) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(nombresEtiqueta[e] ?? e),
                      selected: _filtroEtiqueta == e,
                      onSelected: (_) => setState(
                          () => _filtroEtiqueta = _filtroEtiqueta == e ? null : e),
                    ),
                  )),
            ],
          ),
        ),

        // ---- Listado ----
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
                AppTheme.lg, AppTheme.xs, AppTheme.lg, AppTheme.xxl),
            children: [
              if (widget.misRecetas.isNotEmpty && _filtroEtiqueta == null) ...[
                const KSectionTitle('Mis recetas'),
                ...widget.misRecetas
                    .where((r) => filtradas.contains(r))
                    .map(_tarjetaReceta),
                const SizedBox(height: AppTheme.md),
              ],
              ...['desayuno', 'comida', 'cena', 'snack'].map((m) {
                final delMomento = filtradas
                    .where((r) => r.momento == m && !r.propia)
                    .toList();
                if (delMomento.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    KSectionTitle(
                        '${m[0].toUpperCase()}${m.substring(1)} · ${delMomento.length}'),
                    ...delMomento.map(_tarjetaReceta),
                    const SizedBox(height: AppTheme.md),
                  ],
                );
              }),
              if (filtradas.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(AppTheme.xl),
                  child: Text('Ninguna receta con ese filtro',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium),
                ),
              const SizedBox(height: AppTheme.xs),
              OutlinedButton.icon(
                onPressed: widget.onCrearReceta,
                icon: const Icon(Icons.add, size: 19),
                label: const Text('Crear mi receta'),
              ),
              const SizedBox(height: AppTheme.sm),
              Text(
                'La despensa te deja usar tus productos escaneados en '
                'cualquier receta. Ábrela desde el detalle de una receta.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (widget.despensa.cuantos > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: KBadge(
                      '${widget.despensa.cuantos} ingredientes con tu marca',
                      icon: Icons.inventory_2_outlined,
                      background: c.surfaceAlt,
                      foreground: c.textSecondary),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tarjetaReceta(Recipe r) {
    final c = context.c;
    final macros = _macrosCon(r);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.sm),
      child: KCard(
        onTap: () => widget.onVerReceta(r),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(r.nombre,
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                if (r.propia)
                  PopupMenuButton<String>(
                    icon: Icon(Icons.more_vert, size: 19, color: c.textMuted),
                    padding: EdgeInsets.zero,
                    onSelected: (v) =>
                        v == 'editar' ? widget.onEditarReceta(r) : widget.onBorrarReceta(r),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'editar', child: Text('Editar')),
                      PopupMenuItem(value: 'borrar', child: Text('Borrar')),
                    ],
                  )
                else
                  Icon(Icons.chevron_right, color: c.textMuted),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                KBadge('${macros.kcal} kcal'),
                KBadge('${macros.proteina.round()} g prot',
                    background: c.surfaceAlt, foreground: c.textSecondary),
                KBadge('${r.minutos} min',
                    background: c.surfaceAlt, foreground: c.textSecondary),
                if (r.etiquetas.contains('dulce_sano'))
                  KBadge('Capricho sano',
                      background: c.surfaceAlt,
                      foreground: c.textSecondary)
                else if (r.etiquetas.contains('ligera'))
                  KBadge('Ligera',
                      background: c.surfaceAlt,
                      foreground: c.textSecondary)
                else if (r.etiquetas.contains('vegetariano'))
                  KBadge('Vegetariana',
                      background: c.surfaceAlt,
                      foreground: c.textSecondary),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Macros usando los productos de la despensa cuando los hay
  /// Macros POR RACIÓN, usando los productos de la despensa si los hay
  ({int kcal, double proteina, double carbos, double grasa}) _macrosCon(
      Recipe r) {
    var kcal = 0;
    var p = 0.0, cb = 0.0, g = 0.0;
    for (final i in r.ingredientes) {
      final f = widget.despensa.resolver(i.foodId, FoodCatalog.porId(i.foodId));
      if (f == null) continue;
      kcal += f.kcalPara(i.gramos);
      p += f.proteinaPara(i.gramos);
      cb += f.carbosPara(i.gramos);
      g += f.grasaPara(i.gramos);
    }
    final n = r.raciones < 1 ? 1 : r.raciones;
    return (
      kcal: (kcal / n).round(),
      proteina: p / n,
      carbos: cb / n,
      grasa: g / n,
    );
  }
}
