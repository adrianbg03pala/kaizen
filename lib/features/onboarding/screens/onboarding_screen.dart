import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kaizen_ui.dart';
import '../../../core/services/resolucion_alimentos.dart';
import '../../../core/models/user_preferences.dart';
import '../../../core/models/gym_profile.dart';
import '../../../core/providers/user_preferences_provider.dart';
import '../../../core/services/gym_service.dart';

/// Onboarding único.
///
/// Flujo:
///   1. ¿Gym o running?
///   2. Preguntas de la disciplina elegida
///   3. ¿Quieres nutrición?  → si sí, preguntas de nutrición
///   4. Guarda todo y genera el plan
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _step = 0;
  bool _saving = false;

  // Disciplina
  String? _tipo; // 'gym' | 'running'

  // Running
  String? _distancia; // '5k' | '10k'
  int? _diasRunning;

  // Gym
  int _diasGym = 3;
  final Set<String> _equipo = {};
  String _nivel = 'principiante';
  String _objetivo = 'ganar musculo';
  final Set<String> _musculos = {};

  // Nutrición
  bool? _quiereNutricion;
  final _pesoCtrl = TextEditingController();
  final _alturaCtrl = TextEditingController();
  final _edadCtrl = TextEditingController();
  // Sin valor inicial a proposito: el usuario tiene que elegir. Antes venia
  // 'hombre' preseleccionado, de modo que quien pasaba de largo obtenia el
  // calculo masculino sin haberlo decidido.
  String? _sexo;
  String _objNutricion = 'mantener';
  String _actividad = 'moderado';

  /// Cadena de supermercado habitual, para resolver los ingredientes
  /// de las recetas contra productos reales de esa marca.
  String _cadena = ResolucionAlimentos.cadenaPorDefecto;

  @override
  void dispose() {
    _pesoCtrl.dispose();
    _alturaCtrl.dispose();
    _edadCtrl.dispose();
    super.dispose();
  }

  // ----------------------------------------------------------
  //  PASOS DINÁMICOS
  // ----------------------------------------------------------
  List<_Step> get _steps {
    final steps = <_Step>[
      // El subtitulo decia "Podras cambiarlo cuando quieras", y no es
      // cierto: cambiar de disciplina obliga a restablecer los datos.
      _Step('¿Qué quieres entrenar?', 'Para cambiarlo después tendrás que '
          'restablecer tus datos', _buildTipo, () => _tipo != null),
    ];

    if (_tipo == 'running') {
      steps.add(_Step('¿Qué distancia?', 'Los planes duran 8 semanas',
          _buildDistancia, () => _distancia != null));
      steps.add(_Step('¿Cuántos días a la semana?', 'Sé realista con tu agenda',
          _buildDiasRunning, () => _diasRunning != null));
    } else if (_tipo == 'gym') {
      steps.add(_Step('¿Cuántos días a la semana?',
          'Repartiremos los grupos musculares', _buildDiasGym, () => true));
      steps.add(_Step('¿Qué material tienes?', 'Solo verás ejercicios que puedas hacer',
          _buildEquipo, () => _equipo.isNotEmpty));
      steps.add(_Step('¿Cuál es tu nivel?', 'Ajusta series, repeticiones y dificultad',
          _buildNivel, () => true));
      steps.add(_Step('¿Cuál es tu objetivo?', 'Define el rango de repeticiones',
          _buildObjetivo, () => true));
      steps.add(_Step('¿En qué te quieres centrar?', 'Puedes elegir varios',
          _buildMusculos, () => _musculos.isNotEmpty));
    }

    steps.add(_Step('¿Quieres seguimiento de nutrición?',
        'Calorías, recetas y lista de la compra', _buildNutricion,
        () => _quiereNutricion != null));

    if (_quiereNutricion == true) {
      steps.add(_Step('Cuéntanos sobre ti', 'Para calcular tus calorías diarias',
          _buildDatosFisicos, _datosFisicosValidos));
      steps.add(_Step('¿Cuál es tu meta?', 'Ajustamos las calorías a tu objetivo',
          _buildObjNutricion, () => true));
      steps.add(_Step('¿Cuánto te mueves al día?', 'Sin contar el entrenamiento',
          _buildActividad, () => true));
      steps.add(_Step('¿Dónde sueles comprar?',
          'Usaremos productos de tu súper para calcular las recetas',
          _buildCadena, () => true));
    }

    return steps;
  }

  bool _datosFisicosValidos() {
    final peso = double.tryParse(_pesoCtrl.text.replaceAll(',', '.'));
    final altura = int.tryParse(_alturaCtrl.text);
    final edad = int.tryParse(_edadCtrl.text);
    return _sexo != null &&
        peso != null &&
        peso > 25 &&
        peso < 300 &&
        altura != null &&
        altura > 100 &&
        altura < 250 &&
        edad != null &&
        edad > 10 &&
        edad < 100;
  }

  // ----------------------------------------------------------
  //  NAVEGACIÓN
  // ----------------------------------------------------------
  void _next() {
    final steps = _steps;
    if (_step >= steps.length - 1) {
      _finish();
    } else {
      setState(() => _step++);
    }
  }

  void _back() {
    if (_step > 0) setState(() => _step--);
  }

  Future<void> _finish() async {
    setState(() => _saving = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('Sesión no iniciada');

      int? calorias;
      if (_quiereNutricion == true) {
        calorias = UserPreferences.calcularCalorias(
          pesoKg: double.parse(_pesoCtrl.text.replaceAll(',', '.')),
          alturaCm: int.parse(_alturaCtrl.text),
          edad: int.parse(_edadCtrl.text),
          // La validacion del paso impide continuar sin elegir, pero si por
          // cualquier via llegara sin valor se usa el intermedio en lugar de
          // caer en uno de los dos sexos por defecto.
          sexo: _sexo ?? 'no_indicado',
          objetivo: _objNutricion,
          actividad: _actividad,
        );
      }

      final prefs = UserPreferences(
        uid: user.uid,
        trainingType: _tipo!,
        wantsNutrition: _quiereNutricion ?? false,
        onboardingCompleted: true,
        distance: _distancia,
        daysPerWeekRunning: _diasRunning,
        weightKg: _quiereNutricion == true
            ? double.tryParse(_pesoCtrl.text.replaceAll(',', '.'))
            : null,
        heightCm:
            _quiereNutricion == true ? int.tryParse(_alturaCtrl.text) : null,
        age: _quiereNutricion == true ? int.tryParse(_edadCtrl.text) : null,
        sex: _quiereNutricion == true ? _sexo : null,
        nutritionGoal: _quiereNutricion == true ? _objNutricion : null,
        cadenaHabitual: _quiereNutricion == true ? _cadena : null,
        activityLevel: _quiereNutricion == true ? _actividad : null,
        dailyCalories: calorias,
        createdAt: DateTime.now(),
      );

      await ref.read(userPreferencesProvider.notifier).savePreferences(prefs);

      // Si eligió gym, generamos su rutina ahora mismo
      if (_tipo == 'gym') {
        final perfil = GymProfile(
          uid: user.uid,
          days: _diasGym,
          equipamiento: _equipo.toList(),
          level: _nivel,
          objetivo: _objetivo,
          musculos: _musculos.toList(),
          createdAt: DateTime.now(),
        );
        await GymService.saveGymProfile(user.uid, perfil);

        final ejercicios = await GymService.getAllExercises();
        final plan = GymService.generatePlan(user.uid, perfil, ejercicios);
        await GymService.savePlan(user.uid, plan);
      }

      if (mounted) context.go('/');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('No se pudo guardar: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ----------------------------------------------------------
  //  BUILD
  // ----------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final steps = _steps;
    final safeIndex = _step.clamp(0, steps.length - 1);
    final current = steps[safeIndex];
    final c = context.c;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // ---- Cabecera con progreso ----
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppTheme.lg, AppTheme.md, AppTheme.lg, AppTheme.md),
              child: Row(
                children: [
                  if (safeIndex > 0)
                    GestureDetector(
                      onTap: _back,
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: c.surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: c.border),
                        ),
                        child: Icon(Icons.arrow_back, size: 19, color: c.text),
                      ),
                    )
                  else
                    const SizedBox(width: 38),
                  const SizedBox(width: AppTheme.md),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                      child: LinearProgressIndicator(
                        value: (safeIndex + 1) / steps.length,
                        minHeight: 6,
                        backgroundColor: c.border,
                        valueColor: AlwaysStoppedAnimation(c.accent),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTheme.md),
                  SizedBox(
                    width: 38,
                    child: Text(
                      '${safeIndex + 1}/${steps.length}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ),
                ],
              ),
            ),

            // ---- Contenido ----
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: AppTheme.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: AppTheme.md),
                    Text(current.title,
                        style: Theme.of(context).textTheme.displaySmall),
                    const SizedBox(height: AppTheme.xs),
                    Text(current.subtitle,
                        style: Theme.of(context).textTheme.bodyMedium),
                    const SizedBox(height: AppTheme.lg),
                    current.builder(),
                    const SizedBox(height: AppTheme.xl),
                  ],
                ),
              ),
            ),

            // ---- Botón ----
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppTheme.lg, AppTheme.xs, AppTheme.lg, AppTheme.md),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed:
                      (_saving || !current.valid()) ? null : _next,
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        )
                      : Text(safeIndex == steps.length - 1
                          ? 'Crear mi plan'
                          : 'Continuar'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ----------------------------------------------------------
  //  PANTALLAS DE CADA PASO
  // ----------------------------------------------------------
  Widget _buildTipo() {
    return Column(
      children: [
        KOptionTile(
          label: 'Gimnasio',
          subtitle: 'Rutina de pesas adaptada a tu material',
          icon: Icons.fitness_center,
          selected: _tipo == 'gym',
          onTap: () => setState(() => _tipo = 'gym'),
        ),
        KOptionTile(
          label: 'Running',
          subtitle: 'Plan de 8 semanas para 5K o 10K',
          icon: Icons.directions_run,
          selected: _tipo == 'running',
          onTap: () => setState(() => _tipo = 'running'),
        ),
      ],
    );
  }

  Widget _buildDistancia() {
    return Column(
      children: [
        KOptionTile(
          label: '5 kilómetros',
          subtitle: 'Ideal si empiezas desde cero',
          icon: Icons.flag_outlined,
          selected: _distancia == '5k',
          onTap: () => setState(() => _distancia = '5k'),
        ),
        KOptionTile(
          label: '10 kilómetros',
          subtitle: 'Si ya corres con cierta soltura',
          icon: Icons.emoji_events_outlined,
          selected: _distancia == '10k',
          onTap: () => setState(() => _distancia = '10k'),
        ),
      ],
    );
  }

  Widget _buildDiasRunning() {
    return Column(
      children: [3, 4, 5].map((d) {
        return KOptionTile(
          label: '$d días',
          subtitle: switch (d) {
            3 => 'Más descanso entre sesiones',
            4 => 'El equilibrio recomendado',
            _ => 'Progreso más rápido',
          },
          selected: _diasRunning == d,
          onTap: () => setState(() => _diasRunning = d),
        );
      }).toList(),
    );
  }

  Widget _buildDiasGym() {
    final c = context.c;
    return Column(
      children: [
        KFeatureCard(
          padding: const EdgeInsets.symmetric(
              vertical: AppTheme.lg, horizontal: AppTheme.lg),
          child: Column(
            children: [
              Text(
                '$_diasGym',
                style: Theme.of(context)
                    .textTheme
                    .displayLarge
                    ?.copyWith(color: c.accent, fontSize: 52),
              ),
              Text(
                _diasGym == 1 ? 'día por semana' : 'días por semana',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: c.onFeatureMuted),
              ),
              const SizedBox(height: AppTheme.md),
              Text(
                switch (_diasGym) {
                  3 => 'Empuje · Tirón · Pierna',
                  4 => 'Pecho · Espalda · Pierna · Hombro',
                  5 => 'Un grupo muscular por día',
                  6 => 'Doble ciclo empuje/tirón/pierna',
                  _ => 'Rutina de volumen alto',
                },
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(color: Colors.white),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTheme.lg),
        Slider(
          value: _diasGym.toDouble(),
          min: 3,
          max: 7,
          divisions: 4,
          onChanged: (v) => setState(() => _diasGym = v.round()),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppTheme.sm),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [3, 4, 5, 6, 7]
                .map((d) => Text('$d',
                    style: Theme.of(context).textTheme.labelSmall))
                .toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildEquipo() {
    const sueltos = [
      ('Mancuernas', Icons.fitness_center),
      ('Barra', Icons.horizontal_rule),
      ('Banco', Icons.airline_seat_flat),
      ('Máquinas', Icons.settings),
      ('Peso corporal', Icons.accessibility_new),
    ];

    final soloGimnasio = _equipo.contains('Gimnasio');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Atajo: voy a un gimnasio y tengo de todo
        KOptionTile(
          label: 'Voy a un gimnasio',
          subtitle: 'Tengo máquinas, barras, mancuernas y poleas',
          icon: Icons.apartment,
          selected: soloGimnasio,
          onTap: () => setState(() {
            if (soloGimnasio) {
              _equipo.remove('Gimnasio');
            } else {
              _equipo
                ..clear()
                ..add('Gimnasio');
            }
          }),
        ),
        const SizedBox(height: AppTheme.sm),
        Row(
          children: [
            Expanded(child: Divider(color: context.c.border)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppTheme.sm),
              child: Text('o elige lo que tengas',
                  style: Theme.of(context).textTheme.labelSmall),
            ),
            Expanded(child: Divider(color: context.c.border)),
          ],
        ),
        const SizedBox(height: AppTheme.sm),
        Opacity(
          opacity: soloGimnasio ? 0.4 : 1,
          child: IgnorePointer(
            ignoring: soloGimnasio,
            child: Column(
              children: sueltos.map((o) {
                return KOptionTile(
                  label: o.$1,
                  icon: o.$2,
                  multi: true,
                  selected: _equipo.contains(o.$1),
                  onTap: () => setState(() {
                    _equipo.contains(o.$1)
                        ? _equipo.remove(o.$1)
                        : _equipo.add(o.$1);
                  }),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNivel() {
    const opciones = [
      ('principiante', 'Principiante', 'Menos de 6 meses entrenando'),
      ('intermedio', 'Intermedio', 'Entre 6 meses y 2 años'),
      ('avanzado', 'Avanzado', 'Más de 2 años entrenando'),
    ];
    return Column(
      children: opciones.map((o) {
        return KOptionTile(
          label: o.$2,
          subtitle: o.$3,
          selected: _nivel == o.$1,
          onTap: () => setState(() => _nivel = o.$1),
        );
      }).toList(),
    );
  }

  Widget _buildObjetivo() {
    const opciones = [
      ('ganar musculo', 'Ganar músculo', '8–12 repeticiones'),
      ('fuerza', 'Ganar fuerza', '5 repeticiones, más peso'),
      ('definicion', 'Definir', '15 repeticiones, menos descanso'),
      ('resistencia', 'Resistencia', '20 repeticiones'),
    ];
    return Column(
      children: opciones.map((o) {
        return KOptionTile(
          label: o.$2,
          subtitle: o.$3,
          selected: _objetivo == o.$1,
          onTap: () => setState(() => _objetivo = o.$1),
        );
      }).toList(),
    );
  }

  Widget _buildMusculos() {
    const opciones = [
      'Cuerpo completo',
      'Brazos',
      'Espalda + Pecho',
      'Piernas',
      'Core',
    ];
    return Column(
      children: opciones.map((o) {
        return KOptionTile(
          label: o,
          multi: true,
          selected: _musculos.contains(o),
          onTap: () => setState(() {
            if (o == 'Cuerpo completo') {
              _musculos
                ..clear()
                ..add(o);
            } else {
              _musculos.remove('Cuerpo completo');
              _musculos.contains(o) ? _musculos.remove(o) : _musculos.add(o);
            }
          }),
        );
      }).toList(),
    );
  }

  Widget _buildNutricion() {
    return Column(
      children: [
        KOptionTile(
          label: 'Sí, quiero',
          subtitle: 'Calorías diarias, recetas y lista de la compra',
          icon: Icons.restaurant_menu,
          selected: _quiereNutricion == true,
          onTap: () => setState(() => _quiereNutricion = true),
        ),
        KOptionTile(
          label: 'Ahora no',
          // Decia "Podras activarlo despues" y tampoco era cierto:
          // activarlo obliga a restablecer los datos.
          subtitle: 'Solo entrenamiento. Para activarlo después tendrás '
              'que restablecer tus datos',
          icon: Icons.schedule,
          selected: _quiereNutricion == false,
          onTap: () => setState(() => _quiereNutricion = false),
        ),
      ],
    );
  }

  Widget _buildDatosFisicos() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: KOptionTile(
                label: 'Hombre',
                selected: _sexo == 'hombre',
                onTap: () => setState(() => _sexo = 'hombre'),
              ),
            ),
            const SizedBox(width: AppTheme.sm),
            Expanded(
              child: KOptionTile(
                label: 'Mujer',
                selected: _sexo == 'mujer',
                onTap: () => setState(() => _sexo = 'mujer'),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.sm),
        KOptionTile(
          label: 'Prefiero no decirlo',
          selected: _sexo == 'no_indicado',
          onTap: () => setState(() => _sexo = 'no_indicado'),
        ),
        if (_sexo == 'no_indicado') ...[
          const SizedBox(height: AppTheme.xs),
          Text(
            'La fórmula que calcula tu gasto energético distingue entre '
            'hombre y mujer. Al no indicarlo usaremos un valor intermedio, '
            'así que tu objetivo será algo menos preciso. Podrás ajustarlo '
            'igualmente, y el seguimiento del peso lo corregirá con el uso.',
            style: TextStyle(fontSize: 12, color: context.c.textSecondary),
          ),
        ],
        const SizedBox(height: AppTheme.xs),
        _campo(_pesoCtrl, 'Peso', 'kg', '70'),
        const SizedBox(height: AppTheme.sm),
        _campo(_alturaCtrl, 'Altura', 'cm', '175'),
        const SizedBox(height: AppTheme.sm),
        _campo(_edadCtrl, 'Edad', 'años', '25'),
      ],
    );
  }

  Widget _campo(
      TextEditingController ctrl, String label, String sufijo, String hint) {
    return TextField(
      controller: ctrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        suffixText: sufijo,
      ),
    );
  }

  Widget _buildObjNutricion() {
    const opciones = [
      ('perder', 'Perder grasa', 'Déficit de 400 kcal al día'),
      ('mantener', 'Mantener peso', 'Calorías de mantenimiento'),
      ('ganar', 'Ganar masa', 'Superávit de 350 kcal al día'),
    ];
    return Column(
      children: opciones.map((o) {
        return KOptionTile(
          label: o.$2,
          subtitle: o.$3,
          selected: _objNutricion == o.$1,
          onTap: () => setState(() => _objNutricion = o.$1),
        );
      }).toList(),
    );
  }

  Widget _buildCadena() {
    return Column(
      children: ResolucionAlimentos.nombres.entries.map((e) {
        return KOptionTile(
          label: e.value,
          subtitle: e.key == ResolucionAlimentos.sinPreferencia
              ? 'Cogeremos el producto con mejores datos'
              : 'Buscaremos productos de ${e.value}',
          selected: _cadena == e.key,
          onTap: () => setState(() => _cadena = e.key),
        );
      }).toList(),
    );
  }

  Widget _buildActividad() {
    const opciones = [
      ('sedentario', 'Sedentario', 'Trabajo de oficina, poco movimiento'),
      ('ligero', 'Ligero', 'Camino un poco cada día'),
      ('moderado', 'Moderado', 'De pie o caminando a menudo'),
      ('alto', 'Alto', 'Trabajo físico'),
    ];
    return Column(
      children: opciones.map((o) {
        return KOptionTile(
          label: o.$2,
          subtitle: o.$3,
          selected: _actividad == o.$1,
          onTap: () => setState(() => _actividad = o.$1),
        );
      }).toList(),
    );
  }
}

class _Step {
  final String title;
  final String subtitle;
  final Widget Function() builder;
  final bool Function() valid;
  const _Step(this.title, this.subtitle, this.builder, this.valid);
}
