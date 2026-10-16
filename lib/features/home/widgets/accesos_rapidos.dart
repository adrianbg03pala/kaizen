// Accesos directos a lo que se registra a diario.
//
// Registrar una comida estaba a tres toques: Nutricion, pestana Diario,
// bloque del momento del dia. Como es la accion mas repetida de la
// aplicacion, se saca a la pantalla de inicio.

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

class AccesosRapidos extends StatelessWidget {
  final void Function(String momento) onRegistrar;
  final VoidCallback onEscanear;
  final VoidCallback onAgua;

  const AccesosRapidos({
    super.key,
    required this.onRegistrar,
    required this.onEscanear,
    required this.onAgua,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _Acceso(
          icono: Icons.wb_sunny_outlined,
          etiqueta: 'Desayuno',
          onTap: () => onRegistrar('desayuno'),
        ),
        _Acceso(
          icono: Icons.restaurant,
          etiqueta: 'Comida',
          onTap: () => onRegistrar('comida'),
        ),
        _Acceso(
          icono: Icons.nightlight_outlined,
          etiqueta: 'Cena',
          onTap: () => onRegistrar('cena'),
        ),
        _Acceso(
          icono: Icons.cookie_outlined,
          etiqueta: 'Snack',
          onTap: () => onRegistrar('snack'),
        ),
        _Acceso(
          icono: Icons.local_drink_outlined,
          etiqueta: 'Agua',
          onTap: onAgua,
        ),
        _Acceso(
          icono: Icons.qr_code_scanner,
          etiqueta: 'Escanear',
          onTap: onEscanear,
          destacado: true,
        ),
      ],
    );
  }
}

class _Acceso extends StatelessWidget {
  final IconData icono;
  final String etiqueta;
  final VoidCallback onTap;
  final bool destacado;

  const _Acceso({
    required this.icono,
    required this.etiqueta,
    required this.onTap,
    this.destacado = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppTheme.xs),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: destacado ? c.accent : c.surfaceAlt,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                ),
                child: Icon(
                  icono,
                  size: 21,
                  color: destacado ? c.onAccent : c.text,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                etiqueta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
