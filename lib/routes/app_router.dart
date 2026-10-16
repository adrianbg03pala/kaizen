import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/theme/app_theme.dart';
import '../core/providers/user_preferences_provider.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/onboarding/screens/onboarding_screen.dart';
import '../features/home/screens/home_screen.dart';
import '../features/plan/screens/plan_screen.dart';
import '../features/nutrition/screens/nutrition_screen.dart';
import '../features/profile/screens/profile_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/login',
    routes: [
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        name: 'onboarding',
        builder: (_, __) => const OnboardingScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => _MainShell(child: child),
        routes: [
          GoRoute(path: '/', name: 'home', builder: (_, __) => const HomeScreen()),
          GoRoute(path: '/plan', name: 'plan', builder: (_, __) => const PlanScreen()),
          GoRoute(
              path: '/nutrition',
              name: 'nutrition',
              // Los accesos rápidos de Inicio pasan qué hacer al llegar:
              // abrir el buscador en un momento del día o el escáner.
              builder: (_, state) {
                final extra = state.extra;
                return NutritionScreen(
                  accionInicial: extra is Map<String, dynamic>
                      ? extra['accion'] as String?
                      : null,
                  momentoInicial: extra is Map<String, dynamic>
                      ? extra['momento'] as String?
                      : null,
                );
              }),
          GoRoute(
              path: '/profile',
              name: 'profile',
              builder: (_, __) => const ProfileScreen()),
        ],
      ),
    ],
  );
});

/// Barra inferior. Las pestañas dependen del plan que eligió el usuario:
///   Inicio · Entrenamiento · [Nutrición] · Perfil
class _MainShell extends ConsumerStatefulWidget {
  final Widget child;
  const _MainShell({required this.child});

  @override
  ConsumerState<_MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<_MainShell> {
  bool _cargado = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _cargarPrefs());
  }

  Future<void> _cargarPrefs() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    if (ref.read(userPreferencesProvider) == null) {
      await ref.read(userPreferencesProvider.notifier).loadPreferences(user.uid);
    }
    if (mounted) setState(() => _cargado = true);
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(userPreferencesProvider);
    final esRunning = prefs?.isRunning ?? false;
    final conNutricion = prefs?.wantsNutrition ?? false;

    final tabs = <_Tab>[
      const _Tab('/', 'Inicio', Icons.home_outlined, Icons.home),
      _Tab(
        '/plan',
        esRunning ? 'Carreras' : 'Entreno',
        esRunning ? Icons.directions_run_outlined : Icons.fitness_center,
        esRunning ? Icons.directions_run : Icons.fitness_center,
      ),
      if (conNutricion)
        const _Tab('/nutrition', 'Nutrición', Icons.restaurant_menu_outlined,
            Icons.restaurant_menu),
      const _Tab('/profile', 'Perfil', Icons.person_outline, Icons.person),
    ];

    final ruta = GoRouterState.of(context).uri.path;
    var indice = tabs.indexWhere((t) => t.ruta == ruta);
    if (indice < 0) indice = 0;

    if (!_cargado && prefs == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      body: widget.child,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: context.c.border)),
        ),
        child: NavigationBar(
          selectedIndex: indice,
          onDestinationSelected: (i) => context.go(tabs[i].ruta),
          destinations: tabs
              .map((t) => NavigationDestination(
                    icon: Icon(t.icono),
                    selectedIcon: Icon(t.iconoActivo),
                    label: t.etiqueta,
                  ))
              .toList(),
        ),
      ),
    );
  }
}

class _Tab {
  final String ruta;
  final String etiqueta;
  final IconData icono;
  final IconData iconoActivo;
  const _Tab(this.ruta, this.etiqueta, this.icono, this.iconoActivo);
}
