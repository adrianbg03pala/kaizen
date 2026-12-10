import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kaizen_ui.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/user_preferences_provider.dart';
import '../widgets/condiciones_uso.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  bool _cargando = false;
  String? _error;

  Future<void> _entrar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      final authService = ref.read(authServiceProvider);
      final user = await authService.signInWithGoogle();

      if (user != null && mounted) {
        await ref
            .read(userPreferencesProvider.notifier)
            .loadPreferences(user.uid);
        if (!mounted) return;

        // Se reutiliza lo que loadPreferences acaba de dejar en el estado:
        // volver a leer el documento seria una segunda lectura del mismo
        // dato en el mismo instante.
        final prefs = ref.read(userPreferencesProvider);

        if (prefs != null && prefs.onboardingCompleted) {
          context.go('/');
        } else {
          context.go('/onboarding');
        }
      }
    } catch (e) {
      if (mounted) setState(() => _error = 'No se pudo iniciar sesión');
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.lg),
          child: Column(
            children: [
              const Spacer(flex: 2),

              // ---- Marca ----
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: c.accent,
                  borderRadius: BorderRadius.circular(AppTheme.radiusXL),
                ),
                child: Icon(Icons.bolt, size: 40, color: c.onAccent),
              ),
              const SizedBox(height: AppTheme.lg),
              Text('KAIZEN',
                  style: Theme.of(context)
                      .textTheme
                      .displayLarge
                      ?.copyWith(letterSpacing: 2)),
              const SizedBox(height: AppTheme.xs),
              Text(
                'Mejora un poco cada día',
                style: Theme.of(context).textTheme.bodyLarge,
              ),

              const Spacer(flex: 2),

              // ---- Qué ofrece ----
              KCard(
                padding: const EdgeInsets.all(AppTheme.md),
                child: Column(
                  children: [
                    _punto(context, Icons.fitness_center,
                        'Rutina de gimnasio adaptada a tu material'),
                    const SizedBox(height: AppTheme.sm),
                    _punto(context, Icons.directions_run,
                        'Planes de 8 semanas para 5 y 10 km'),
                    const SizedBox(height: AppTheme.sm),
                    _punto(context, Icons.restaurant_menu,
                        'Calorías, recetas y lista de la compra'),
                  ],
                ),
              ),

              const Spacer(flex: 2),

              if (_error != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppTheme.sm),
                  decoration: BoxDecoration(
                    color: c.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                  ),
                  child: Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: c.error),
                  ),
                ),
                const SizedBox(height: AppTheme.sm),
              ],

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _cargando ? null : _entrar,
                  child: _cargando
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        )
                      : const Text('Continuar con Google'),
                ),
              ),
              const SizedBox(height: AppTheme.md),

              // Las condiciones tienen que poder leerse antes de aceptarlas.
              // La aplicacion guarda peso, actividad e ingesta, que el RGPD
              // considera datos de categoria especial, asi que el usuario
              // debe saber que se recoge y donde se guarda.
              TextButton(
                onPressed: () => mostrarCondicionesUso(context),
                child: Text(
                  'Al continuar aceptas las condiciones de uso',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        decoration: TextDecoration.underline,
                        decorationColor: c.textSecondary,
                        color: c.textSecondary,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _punto(BuildContext context, IconData icono, String texto) {
    final c = context.c;
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: c.surfaceAlt,
            borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
          ),
          child: Icon(icono, size: 18, color: c.text),
        ),
        const SizedBox(width: AppTheme.sm),
        Expanded(
          child: Text(texto, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    );
  }
}
