import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Componentes compartidos del sistema de diseño KAIZEN.

// ============================================================
//  TARJETA BLANCA
// ============================================================
class KCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool highlighted;

  const KCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppTheme.md),
    this.onTap,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
            border: Border.all(
              color: highlighted ? c.accent : c.border,
              width: highlighted ? 2 : 1,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

// ============================================================
//  BLOQUE OSCURO DESTACADO
// ============================================================
class KFeatureCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const KFeatureCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppTheme.lg),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: context.c.feature,
        borderRadius: BorderRadius.circular(AppTheme.radiusXL),
      ),
      child: child,
    );
  }
}

// ============================================================
//  ETIQUETA / BADGE
// ============================================================
class KBadge extends StatelessWidget {
  final String text;
  final IconData? icon;
  final Color? background;
  final Color? foreground;

  const KBadge(
    this.text, {
    super.key,
    this.icon,
    this.background,
    this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final bg = background ?? c.accentSoft;
    final fg = foreground ?? c.onAccentSoft;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 5),
          ],
          Text(
            text,
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(color: fg, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

// ============================================================
//  MÉTRICA (número grande + etiqueta)
// ============================================================
class KStat extends StatelessWidget {
  final String value;
  final String label;
  final bool onDark;

  const KStat({
    super.key,
    required this.value,
    required this.label,
    this.onDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: onDark ? Colors.white.withValues(alpha: 0.08) : c.surfaceAlt,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: onDark ? Colors.white : c.text,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: onDark ? c.onFeatureMuted : c.textSecondary,
                ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
//  TÍTULO DE SECCIÓN
// ============================================================
class KSectionTitle extends StatelessWidget {
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  const KSectionTitle(
    this.text, {
    super.key,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            text.toUpperCase(),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: context.c.textSecondary,
                  letterSpacing: 1,
                ),
          ),
          if (actionLabel != null)
            GestureDetector(
              onTap: onAction,
              child: Row(
                children: [
                  Text(
                    actionLabel!,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: context.c.text,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  Icon(Icons.chevron_right, size: 16, color: context.c.text),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================
//  ESTADO VACÍO
// ============================================================
class KEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const KEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: c.surfaceAlt,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 28, color: c.textSecondary),
            ),
            const SizedBox(height: AppTheme.lg),
            Text(title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: AppTheme.xs),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: AppTheme.lg),
              ElevatedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

// ============================================================
//  BARRA DE PROGRESO SEGMENTADA
// ============================================================
class KSegmentedProgress extends StatelessWidget {
  final int total;
  final int completed;
  final double height;

  const KSegmentedProgress({
    super.key,
    required this.total,
    required this.completed,
    this.height = 24,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Row(
      children: List.generate(total, (i) {
        return Expanded(
          child: Container(
            height: height,
            margin: EdgeInsets.only(right: i == total - 1 ? 0 : 4),
            decoration: BoxDecoration(
              color: i < completed ? c.accent : c.border,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        );
      }),
    );
  }
}

// ============================================================
//  FILA DE OPCIÓN SELECCIONABLE (cuestionarios)
// ============================================================
class KOptionTile extends StatelessWidget {
  final String label;
  final String? subtitle;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;
  final bool multi;

  const KOptionTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.icon,
    this.multi = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.sm),
      child: Material(
        color: selected ? c.accentSoft : c.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.md,
              vertical: AppTheme.md,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
              border: Border.all(
                color: selected ? c.accent : c.border,
                width: selected ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 22, color: selected ? c.onAccentSoft : c.text),
                  const SizedBox(width: AppTheme.sm),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: selected ? c.accent : Colors.transparent,
                    shape: multi ? BoxShape.rectangle : BoxShape.circle,
                    borderRadius: multi ? BorderRadius.circular(6) : null,
                    border: Border.all(
                      color: selected ? c.accent : c.border,
                      width: 1.5,
                    ),
                  ),
                  child: selected
                      ? Icon(Icons.check, size: 15, color: c.onAccent)
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
