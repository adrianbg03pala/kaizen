import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kaizen_ui.dart';
import '../../../core/models/user_preferences.dart';
import '../../../core/services/resolucion_alimentos.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/providers/user_preferences_provider.dart';
import '../../../core/services/gym_service.dart';
import '../../../core/services/running_records_service.dart';
import '../../../core/services/completed_sessions_service.dart';
import '../../../core/services/nutrition_service.dart';
import '../../../core/services/set_log_service.dart';
import '../../../core/services/pasos_historico_service.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _reiniciando = false;

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(userPreferencesProvider);
    final modo = ref.watch(themeModeProvider);
    final user = FirebaseAuth.instance.currentUser;
    final c = context.c;

    final nombre =
        user?.displayName ?? user?.email?.split('@').first ?? 'Atleta';
    final inicial = nombre.isEmpty ? 'K' : nombre[0].toUpperCase();

    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: AbsorbPointer(
        absorbing: _reiniciando,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              AppTheme.lg, 0, AppTheme.lg, AppTheme.xxl),
          children: [
            // ---------- Cabecera ----------
            KCard(
              padding: const EdgeInsets.all(AppTheme.md),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration:
                        BoxDecoration(color: c.accent, shape: BoxShape.circle),
                    child: Center(
                      child: Text(
                        inicial,
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(color: c.onAccent),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTheme.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(nombre,
                            style: Theme.of(context).textTheme.titleLarge),
                        Text(user?.email ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTheme.lg),

            // ---------- Plan actual ----------
            const KSectionTitle('Tu plan'),
            KCard(
              child: Column(
                children: [
                  _fila(
                    icono: (prefs?.isRunning ?? false)
                        ? Icons.directions_run
                        : Icons.fitness_center,
                    titulo:
                        (prefs?.isRunning ?? false) ? 'Running' : 'Gimnasio',
                    valor: (prefs?.isRunning ?? false)
                        ? '${prefs?.distance?.toUpperCase() ?? "5K"} · ${prefs?.daysPerWeekRunning ?? 3} días por semana'
                        : 'Rutina personalizada',
                  ),
                  if (prefs?.wantsNutrition ?? false) ...[
                    Divider(color: c.border, height: AppTheme.lg),
                    _fila(
                      icono: Icons.restaurant_menu,
                      titulo: 'Nutrición',
                      valor: '${prefs?.dailyCalories ?? 0} kcal al día',
                    ),
                    Divider(color: c.border, height: AppTheme.lg),
                    InkWell(
                      onTap: () => _elegirCadena(prefs),
                      borderRadius:
                          BorderRadius.circular(AppTheme.radiusSmall),
                      child: _fila(
                        icono: Icons.storefront,
                        titulo: 'Dónde compras',
                        valor: ResolucionAlimentos.nombres[
                                prefs?.cadenaHabitual ??
                                    ResolucionAlimentos.cadenaPorDefecto] ??
                            'Mercadona',
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppTheme.sm),

            // ---------- Cambiar de plan ----------
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _reiniciando ? null : _cambiarPlan,
                icon: _reiniciando
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2.2),
                      )
                    : const Icon(Icons.restart_alt, size: 20),
                label: Text(_reiniciando
                    ? 'Borrando tus datos…'
                    : 'Cambiar de plan'),
              ),
            ),
            const SizedBox(height: AppTheme.xs),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppTheme.xs),
              child: Text(
                'Borra tu rutina, tu historial y tus datos de nutrición, '
                'y vuelve a empezar desde las preguntas iniciales.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            const SizedBox(height: AppTheme.lg),

            // ---------- Apariencia ----------
            const KSectionTitle('Apariencia'),
            KCard(
              child: Column(
                children: [
                  _opcionTema(ThemeMode.light, 'Claro',
                      Icons.light_mode_outlined, modo),
                  Divider(color: c.border, height: AppTheme.md),
                  _opcionTema(
                      ThemeMode.dark, 'Oscuro', Icons.dark_mode_outlined, modo),
                  Divider(color: c.border, height: AppTheme.md),
                  _opcionTema(ThemeMode.system, 'Según el móvil',
                      Icons.smartphone, modo),
                ],
              ),
            ),
            const SizedBox(height: AppTheme.lg),

            // ---------- Cuenta ----------
            const KSectionTitle('Cuenta'),
            KCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                ),
                leading: Icon(Icons.logout, color: c.error),
                title: Text('Cerrar sesión',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(color: c.error)),
                onTap: _cerrarSesion,
              ),
            ),
            const SizedBox(height: AppTheme.lg),
            Center(
              child: Text('KAIZEN · 改善',
                  style: Theme.of(context).textTheme.labelSmall),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  Widget _fila({
    required IconData icono,
    required String titulo,
    required String valor,
  }) {
    final c = context.c;
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: c.surfaceAlt,
            borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
          ),
          child: Icon(icono, size: 20, color: c.text),
        ),
        const SizedBox(width: AppTheme.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titulo, style: Theme.of(context).textTheme.titleMedium),
              Text(valor, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }

  Widget _opcionTema(
      ThemeMode modo, String label, IconData icono, ThemeMode actual) {
    final c = context.c;
    final activo = modo == actual;
    return InkWell(
      onTap: () => ref.read(themeModeProvider.notifier).set(modo),
      borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Icon(icono, size: 20, color: activo ? c.text : c.textSecondary),
            const SizedBox(width: AppTheme.sm),
            Expanded(
              child:
                  Text(label, style: Theme.of(context).textTheme.titleMedium),
            ),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: activo ? c.accent : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(
                    color: activo ? c.accent : c.border, width: 1.5),
              ),
              child:
                  activo ? Icon(Icons.check, size: 15, color: c.onAccent) : null,
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  //  CAMBIAR DE PLAN
  // ==========================================================
  /// Cambia la cadena de supermercado con la que se resuelven los
  /// ingredientes de las recetas.
  Future<void> _elegirCadena(UserPreferences? prefs) async {
    final actual =
        prefs?.cadenaHabitual ?? ResolucionAlimentos.cadenaPorDefecto;

    final elegida = await showModalBottomSheet<String>(
      context: context,
      builder: (dialogCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppTheme.md),
              child: Text('¿Dónde sueles comprar?',
                  style: Theme.of(dialogCtx).textTheme.titleLarge),
            ),
            ...ResolucionAlimentos.nombres.entries.map((e) => ListTile(
                  title: Text(e.value),
                  trailing: e.key == actual
                      ? Icon(Icons.check, color: context.c.accent)
                      : null,
                  onTap: () => Navigator.pop(dialogCtx, e.key),
                )),
            const SizedBox(height: AppTheme.sm),
          ],
        ),
      ),
    );

    if (elegida == null || elegida == actual || prefs == null) return;

    await ref
        .read(userPreferencesProvider.notifier)
        .savePreferences(prefs.copyWith(cadenaHabitual: elegida));
    ResolucionAlimentos.limpiarCache();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(
          'Ahora usaremos productos de '
          '${ResolucionAlimentos.nombres[elegida]}')),
    );
  }

  Future<void> _cambiarPlan() async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('¿Empezar de cero?'),
        content: const Text(
          'Se borrarán tu rutina, tu historial de entrenamientos y tus datos '
          'de nutrición. Después volverás a las preguntas iniciales.\n\n'
          'Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: Text('Borrar y empezar',
                style: TextStyle(color: context.c.error)),
          ),
        ],
      ),
    );

    if (confirmado != true || !mounted) return;

    // Capturamos el router AHORA: después de los await el contexto
    // puede haber cambiado y la navegación se perdería.
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _reiniciando = true);

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) setState(() => _reiniciando = false);
      router.go('/login');
      return;
    }

    // Cada borrado va por separado: si uno falla, los demás siguen.
    Future<void> intentar(String etiqueta, Future<void> Function() accion) async {
      try {
        await accion();
      } catch (e) {
        debugPrint('Error borrando $etiqueta: $e');
      }
    }

    await intentar('gym', () => GymService.deleteAllGymData(user.uid));
    await intentar('series', () => SetLogService.borrarTodo(user.uid));
    await intentar('carreras',
        () => RunningRecordsService.deleteAllRunningRecords(user.uid));
    await intentar('sesiones',
        () => CompletedSessionsService.deleteAllCompletedSessions(user.uid));
    await intentar('nutrición', () => NutritionService.deleteAll(user.uid));
    await intentar('pasos', () => PasosHistoricoService.borrarTodo(user.uid));
    await intentar('preferencias',
        () => ref.read(userPreferencesProvider.notifier).resetPreferences());

    if (mounted) setState(() => _reiniciando = false);

    messenger.showSnackBar(
      const SnackBar(content: Text('Datos borrados')),
    );
    router.go('/onboarding');
  }

  Future<void> _cerrarSesion() async {
    final router = GoRouter.of(context);
    await FirebaseAuth.instance.signOut();
    router.go('/login');
  }
}
