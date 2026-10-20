// Dialogo para introducir la cantidad en gramos de un alimento.

import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/models/nutrition.dart';
import '../../../core/utils/numeros.dart';

// ============================================================
//  CANTIDAD
// ============================================================
class DialogoCantidad extends StatefulWidget {
  final FoodItem food;
  final int? inicial;
  const DialogoCantidad({super.key, required this.food, this.inicial});

  @override
  State<DialogoCantidad> createState() => DialogoCantidadState();
}

class DialogoCantidadState extends State<DialogoCantidad> {
  late TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(
        text: '${widget.inicial ?? widget.food.racionG}');
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  int get _gramos => int.tryParse(_ctrl.text) ?? 0;

  @override
  Widget build(BuildContext context) {
    final f = widget.food;
    return AlertDialog(
      title: Text(f.nombre, maxLines: 2, overflow: TextOverflow.ellipsis),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (f.marca != null)
            Text(f.marca!, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: AppTheme.sm),
          TextField(
            controller: _ctrl,
            autofocus: true,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration:
                const InputDecoration(labelText: 'Cantidad', suffixText: 'g'),
          ),
          const SizedBox(height: AppTheme.sm),
          Wrap(
            spacing: 6,
            children: [50, 100, 150, 200]
                .map((g) => ActionChip(
                      label: Text('$g g'),
                      onPressed: () {
                        _ctrl.text = '$g';
                        setState(() {});
                      },
                    ))
                .toList(),
          ),
          const SizedBox(height: AppTheme.md),
          Text(
            '${f.kcalPara(_gramos)} kcal · '
            '${Numeros.dec(f.proteinaPara(_gramos), 1)} g prot · '
            '${Numeros.dec(f.carbosPara(_gramos), 1)} g hidr · '
            '${Numeros.dec(f.grasaPara(_gramos), 1)} g gras',
            style: Theme.of(context).textTheme.bodyMedium,
          ),

        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _gramos > 0 ? () => Navigator.pop(context, _gramos) : null,
          child: Text(widget.inicial == null ? 'Añadir' : 'Guardar'),
        ),
      ],
    );
  }
}
