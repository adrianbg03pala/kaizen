// Pestaña de lista de la compra.
//
// Muestra el recuento de productos pendientes y en el carro, y la lista de
// artículos con su cantidad y los envases necesarios. Solo presenta: las
// operaciones sobre la lista las resuelve la pantalla contenedora.

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kaizen_ui.dart';
import '../../../core/models/nutrition.dart';

class TabCompra extends StatelessWidget {
  final List<ShoppingItem> compra;
  final VoidCallback onAgregar;
  final VoidCallback onVaciar;
  final ValueChanged<ShoppingItem> onMarcarComprado;
  final ValueChanged<ShoppingItem> onQuitar;

  const TabCompra({
    super.key,
    required this.compra,
    required this.onAgregar,
    required this.onVaciar,
    required this.onMarcarComprado,
    required this.onQuitar,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final pendientes = compra.where((i) => !i.comprado).length;
    final enCarro = compra.where((i) => i.comprado).length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(AppTheme.lg),
          child: KFeatureCard(
            padding: const EdgeInsets.all(AppTheme.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('COMPRA DE LA SEMANA',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: c.onFeatureMuted, letterSpacing: 1)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('$pendientes',
                              style: Theme.of(context)
                                  .textTheme
                                  .displaySmall
                                  ?.copyWith(color: Colors.white)),
                          Text(
                              pendientes == 1
                                  ? 'producto por comprar'
                                  : 'productos por comprar',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: c.onFeatureMuted)),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('Ya en el carro',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(color: c.onFeatureMuted)),
                        Text('$enCarro',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(color: c.accent)),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: compra.isEmpty
              ? KEmptyState(
                  icon: Icons.shopping_basket_outlined,
                  title: 'Lista vacía',
                  message:
                      'Añade los ingredientes de una receta o mete productos '
                      'sueltos. Calculamos cuántos envases necesitas.',
                  actionLabel: 'Añadir productos',
                  onAction: onAgregar,
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(
                      AppTheme.lg, 0, AppTheme.lg, AppTheme.xxl),
                  children: [
                    ...compra.map((item) => _FilaCompra(
                          item: item,
                          onMarcar: () => onMarcarComprado(item),
                          onQuitar: () => onQuitar(item),
                        )),
                    const SizedBox(height: AppTheme.md),
                    OutlinedButton.icon(
                      onPressed: onAgregar,
                      icon: const Icon(Icons.add, size: 19),
                      label: const Text('Añadir producto'),
                    ),
                    const SizedBox(height: AppTheme.xs),
                    TextButton(
                      onPressed: onVaciar,
                      child: const Text('Vaciar lista'),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// Una línea de la lista: casilla de comprado, nombre, cantidad y descarte.
class _FilaCompra extends StatelessWidget {
  final ShoppingItem item;
  final VoidCallback onMarcar;
  final VoidCallback onQuitar;

  const _FilaCompra({
    required this.item,
    required this.onMarcar,
    required this.onQuitar,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.xs),
      child: KCard(
        padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.sm, vertical: AppTheme.sm),
        onTap: onMarcar,
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: item.comprado ? c.accent : Colors.transparent,
                borderRadius: BorderRadius.circular(7),
                border: Border.all(
                    color: item.comprado ? c.accent : c.border, width: 1.5),
              ),
              child: item.comprado
                  ? Icon(Icons.check, size: 16, color: c.onAccent)
                  : null,
            ),
            const SizedBox(width: AppTheme.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.nombre,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          decoration: item.comprado
                              ? TextDecoration.lineThrough
                              : null,
                          color: item.comprado ? c.textMuted : c.text,
                        ),
                  ),
                  Text(
                    item.gramosNecesarios > 0
                        ? '${item.cantidad} · necesitas ${item.gramosNecesarios} g'
                        : item.cantidad,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppTheme.xs),
            GestureDetector(
              onTap: onQuitar,
              child: Icon(Icons.close, size: 17, color: c.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
