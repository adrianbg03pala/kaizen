import 'package:flutter_test/flutter_test.dart';
import 'package:kaizen_app/core/models/nutrition.dart';
import 'package:kaizen_app/core/utils/fechas.dart';
import 'package:kaizen_app/core/data/food_catalog.dart';
import 'package:kaizen_app/core/services/calorias_adaptativas.dart';
import 'package:kaizen_app/core/services/recomendador_recetas.dart';
import 'package:kaizen_app/core/models/user_preferences.dart';

void main() {
  // ==========================================================
  //  ENVASES
  // ==========================================================
  group('Envases y raciones', () {
    const aceite = FoodItem(
      id: 'aceite',
      nombre: 'Aceite de oliva',
      categoria: 'Grasas',
      kcal100: 884,
      proteina100: 0,
      carbos100: 0,
      grasa100: 100,
      formato: '1 L',
      gramosFormato: 1000,
      racionG: 10,
    );

    test('los envases necesarios se redondean al alza', () {
      expect(aceite.envasesPara(500), 1);
      expect(aceite.envasesPara(1000), 1);
      expect(aceite.envasesPara(1001), 2);
      expect(aceite.envasesPara(2500), 3);
    });

    test('las calorias de una racion salen de los valores por 100 g', () {
      expect(aceite.kcalPara(10), 88);
      expect(aceite.kcalPara(100), 884);
    });

    test('todos los alimentos del catalogo declaran su envase', () {
      for (final f in FoodCatalog.alimentos) {
        expect(f.gramosFormato, greaterThan(0), reason: f.nombre);
        expect(f.formato, isNotEmpty, reason: f.nombre);
      }
    });

    test('las macros de una receta cuadran con sus ingredientes', () {
      final r = FoodCatalog.recetas.first;
      final m = FoodCatalog.macrosReceta(r);
      expect(m.kcal, FoodCatalog.kcalReceta(r));
      expect(m.proteina, closeTo(FoodCatalog.proteinaReceta(r), 0.01));
    });
  });

  group('Lista de la compra', () {
    test('agrupa ingredientes repetidos y redondea a envases', () {
      // Dos recetas que llevan aceite: se compra una sola botella
      final lista = FoodCatalog.listaDeCompra({'aceite_oliva': 20});
      expect(lista.length, 1);
      expect(lista.first.envases, 1);
      expect(lista.first.gramosNecesarios, 20);
    });

    test('si hace falta más de un envase, lo refleja', () {
      final lista = FoodCatalog.listaDeCompra({'pechuga_pollo': 2500});
      expect(lista.first.envases, 3);
      expect(lista.first.cantidad, '3 × 1 kg');
    });

    test('ignora alimentos desconocidos', () {
      final lista = FoodCatalog.listaDeCompra({'no_existe': 500});
      expect(lista, isEmpty);
    });
  });

  // ==========================================================
  //  OBJETIVOS DE MACROS
  // ==========================================================
  group('ObjetivosMacros', () {
    test('las calorías de los macros cuadran con el objetivo', () {
      final o = ObjetivosMacros.calcular(
          kcal: 2500, pesoKg: 75, objetivo: 'mantener');
      final suma = o.proteinaG * 4 + o.carbosG * 4 + o.grasaG * 9;
      expect(suma, closeTo(2500, 15));
    });

    test('en déficit se sube la proteína para conservar músculo', () {
      final perder = ObjetivosMacros.calcular(
          kcal: 2000, pesoKg: 80, objetivo: 'perder');
      final mantener = ObjetivosMacros.calcular(
          kcal: 2000, pesoKg: 80, objetivo: 'mantener');
      expect(perder.proteinaG, greaterThan(mantener.proteinaG));
    });

    test('la proteína está en el rango recomendado por kilo', () {
      final o = ObjetivosMacros.calcular(
          kcal: 2400, pesoKg: 70, objetivo: 'ganar');
      final porKilo = o.proteinaG / 70;
      expect(porKilo, greaterThanOrEqualTo(1.4));
      expect(porKilo, lessThanOrEqualTo(2.5));
    });

    test('ningún macro sale negativo aunque las calorías sean bajas', () {
      final o = ObjetivosMacros.calcular(
          kcal: 1200, pesoKg: 90, objetivo: 'perder');
      expect(o.carbosG, greaterThanOrEqualTo(0));
      expect(o.grasaG, greaterThanOrEqualTo(0));
    });
  });

  // ==========================================================
  //  CALORÍAS ADAPTATIVAS
  // ==========================================================
  group('CaloriasAdaptativas', () {
    List<WeightLog> pesajes(List<double> kg, {int desdeHaceDias = 20}) {
      final hoy = DateTime.now();
      return List.generate(kg.length, (i) {
        final f = hoy.subtract(Duration(days: desdeHaceDias - i));
        return WeightLog(id: '$i', kg: kg[i], fecha: f);
      });
    }

    Map<String, int> ingesta(int kcal, {int dias = 20}) {
      final hoy = DateTime.now();
      return {
        for (var i = 0; i < dias; i++)
          Fechas.clave(hoy.subtract(Duration(days: i))): kcal
      };
    }

    test('la media móvil suaviza los saltos de peso', () {
      // Peso estable con un pico de agua de +1,5 kg
      final serie = CaloriasAdaptativas.tendencia(
          pesajes([80, 80, 81.5, 80, 80, 80]));

      final maximo = serie.map((e) => e.kg).reduce((a, b) => a > b ? a : b);
      expect(maximo, lessThan(81.0),
          reason: 'el pico no debería llegar al valor crudo');
    });

    test('detecta una bajada sostenida de peso', () {
      final serie = CaloriasAdaptativas.tendencia(
          pesajes([82, 81.7, 81.5, 81.2, 81, 80.8, 80.5]));
      final cambio = CaloriasAdaptativas.cambioPorSemana(serie);
      expect(cambio, lessThan(0));
    });

    test('detecta peso estable', () {
      final serie =
          CaloriasAdaptativas.tendencia(pesajes([80, 80.1, 79.9, 80, 80.1]));
      final cambio = CaloriasAdaptativas.cambioPorSemana(serie);
      expect(cambio.abs(), lessThan(0.25));
    });

    test('sin datos suficientes no da una recomendación', () {
      final r = CaloriasAdaptativas.analizar(
        ingestaPorDia: ingesta(2000, dias: 3),
        pesajes: pesajes([80, 80]),
        objetivoActual: 2200,
        objetivo: 'perder',
      );
      expect(r.fiable, isFalse);
      expect(r.objetivoNuevo, r.objetivoAnterior);
      expect(r.explicacion, isNotEmpty);
    });

    test('con peso estable el gasto estimado es la ingesta media', () {
      final r = CaloriasAdaptativas.analizar(
        ingestaPorDia: ingesta(2400),
        pesajes: pesajes(List.filled(12, 80.0)),
        objetivoActual: 2400,
        objetivo: 'mantener',
      );
      expect(r.fiable, isTrue);
      expect(r.gastoEstimado, closeTo(2400, 60));
    });

    test('si baja de peso, el gasto real es mayor que lo que come', () {
      // Baja 0,5 kg en 20 días comiendo 2000 kcal
      final r = CaloriasAdaptativas.analizar(
        ingestaPorDia: ingesta(2000),
        pesajes: pesajes([80, 79.9, 79.8, 79.7, 79.6, 79.5]),
        objetivoActual: 2000,
        objetivo: 'perder',
      );
      expect(r.fiable, isTrue);
      expect(r.gastoEstimado, greaterThan(2000));
    });

    test('nunca recomienda menos de 1200 kcal', () {
      final r = CaloriasAdaptativas.analizar(
        ingestaPorDia: ingesta(900),
        pesajes: pesajes([60, 59, 58, 57, 56, 55]),
        objetivoActual: 1000,
        objetivo: 'perder',
      );
      expect(r.objetivoNuevo, greaterThanOrEqualTo(1200));
    });

    test('no cambia el objetivo más de 250 kcal de golpe', () {
      final r = CaloriasAdaptativas.analizar(
        ingestaPorDia: ingesta(3200),
        pesajes: pesajes(List.filled(12, 80.0)),
        objetivoActual: 1800,
        objetivo: 'mantener',
      );
      expect((r.objetivoNuevo - r.objetivoAnterior).abs(),
          lessThanOrEqualTo(CaloriasAdaptativas.ajusteMaximo));
    });

    test('el suelo de seguridad no puede saltarse el tope de cambio', () {
      // Caso que destapó un fallo: con un objetivo actual muy bajo y un
      // gasto real muy alto, el suelo empujaba el objetivo 600 kcal de
      // golpe. Debe subir poco a poco.
      final r = CaloriasAdaptativas.analizar(
        ingestaPorDia: ingesta(3200),
        pesajes: pesajes(List.filled(12, 80.0)),
        objetivoActual: 1500,
        objetivo: 'perder',
      );
      expect(r.diferencia.abs(), lessThanOrEqualTo(250));
      expect(r.objetivoNuevo, greaterThan(r.objetivoAnterior),
          reason: 'debe acercarse al valor seguro, aunque despacio');
    });

    test('ignora los días en que se olvidó de apuntar', () {
      final hoy = DateTime.now();
      final conHuecos = <String, int>{};
      for (var i = 0; i < 20; i++) {
        // Un día de cada cinco solo registra el desayuno
        conHuecos[Fechas.clave(hoy.subtract(Duration(days: i)))] =
            i % 5 == 0 ? 300 : 2400;
      }

      final r = CaloriasAdaptativas.analizar(
        ingestaPorDia: conHuecos,
        pesajes: pesajes(List.filled(12, 80.0)),
        objetivoActual: 2400,
        objetivo: 'mantener',
      );
      // Si contara los días de 300 kcal, el gasto bajaría mucho
      expect(r.gastoEstimado, greaterThan(2200));
    });

    test('la explicación menciona los días de datos', () {
      final r = CaloriasAdaptativas.analizar(
        ingestaPorDia: ingesta(2400),
        pesajes: pesajes(List.filled(12, 80.0)),
        objetivoActual: 2400,
        objetivo: 'mantener',
      );
      expect(r.explicacion, contains('días'));
    });
  });

  // ==========================================================
  //  DIARIO
  // ==========================================================
  group('FoodLogEntry', () {
    test('calcula los macros a partir del alimento', () {
      final pollo = FoodCatalog.porId('pechuga_pollo')!;
      final e = FoodLogEntry.desde(pollo, 150, 'comida');

      expect(e.kcal, pollo.kcalPara(150));
      expect(e.proteina, closeTo(31 * 1.5, 0.01));
      expect(e.carbos, 0);
    });

    test('la clave de día usa ceros a la izquierda', () {
      final pollo = FoodCatalog.porId('pechuga_pollo')!;
      final e = FoodLogEntry.desde(pollo, 100, 'comida',
          fecha: DateTime(2026, 1, 5));
      expect(e.dia, '2026-01-05');
    });
  });

  group('WaterLog', () {
    test('convierte vasos a mililitros', () {
      const w = WaterLog(dia: '2026-08-26', vasos: 8);
      expect(w.ml, 2000);
      expect(w.litros, 2.0);
    });
  });

  // ==========================================================
  //  CATÁLOGO DE RECETAS
  // ==========================================================
  group('Catálogo de recetas', () {
    test('hay recetas de sobra en cada momento del día', () {
      for (final m in ['desayuno', 'comida', 'cena', 'snack']) {
        expect(FoodCatalog.recetasDe(m).length, greaterThanOrEqualTo(10),
            reason: m);
      }
    });

    test('todos los ingredientes existen en el catálogo', () {
      for (final r in FoodCatalog.recetas) {
        for (final i in r.ingredientes) {
          expect(FoodCatalog.porId(i.foodId), isNotNull,
              reason: '${r.nombre} usa ${i.foodId}');
        }
      }
    });

    test('ninguna receta se queda sin pasos ni sin ingredientes', () {
      for (final r in FoodCatalog.recetas) {
        expect(r.ingredientes, isNotEmpty, reason: r.nombre);
        expect(r.pasos, isNotEmpty, reason: r.nombre);
        expect(r.minutos, greaterThan(0), reason: r.nombre);
      }
    });

    test('los identificadores no se repiten', () {
      final ids = FoodCatalog.recetas.map((r) => r.id).toList();
      expect(ids.length, ids.toSet().length);
    });

    test('las calorías por ración son razonables para su momento', () {
      // Una galleta puede tener 90 kcal; una comida no.
      const minimos = {
        'desayuno': 150,
        'comida': 300,
        'cena': 250,
        'snack': 60,
      };
      for (final r in FoodCatalog.recetas) {
        final kcal = FoodCatalog.kcalReceta(r);
        expect(kcal, greaterThanOrEqualTo(minimos[r.momento]!),
            reason: '${r.nombre} (${r.momento}) · $kcal kcal');
        expect(kcal, lessThan(1100), reason: r.nombre);
      }
    });

    test('hay recetas de capricho sano', () {
      final dulces = FoodCatalog.recetas
          .where((r) => r.etiquetas.contains('dulce_sano'))
          .toList();
      expect(dulces.length, greaterThanOrEqualTo(8));
      // Un capricho sano no debería ser una bomba calórica.
      // kcalReceta ya devuelve el valor POR RACIÓN.
      for (final r in dulces) {
        expect(FoodCatalog.kcalReceta(r), lessThan(600), reason: r.nombre);
      }
    });

    test('las recetas de varias raciones reparten bien las calorías', () {
      final lote =
          FoodCatalog.recetas.where((r) => r.esParaCompartir).toList();
      expect(lote, isNotEmpty,
          reason: 'debería haber recetas tipo muffins o galletas');

      for (final r in lote) {
        // El total en crudo entre las raciones tiene que dar lo que
        // muestra la app
        var total = 0;
        for (final i in r.ingredientes) {
          total += FoodCatalog.porId(i.foodId)!.kcalPara(i.gramos);
        }
        expect(FoodCatalog.kcalReceta(r), (total / r.raciones).round(),
            reason: r.nombre);
      }
    });

    test('una ración lleva menos gramos que la receta entera', () {
      for (final r in FoodCatalog.recetas.where((x) => x.esParaCompartir)) {
        for (final i in r.ingredientes) {
          final porRacion = FoodCatalog.gramosPorRacion(r, i);
          expect(porRacion, lessThan(i.gramos), reason: r.nombre);
          expect(porRacion, greaterThan(0), reason: r.nombre);
        }
      }
    });

    test('la etiqueta ligera se corresponde con las calorías', () {
      for (final r in FoodCatalog.recetas) {
        final kcal = FoodCatalog.kcalReceta(r);
        if (r.etiquetas.contains('ligera')) {
          expect(kcal, lessThan(400), reason: '${r.nombre} · $kcal kcal');
        }
      }
    });

    test('ya no queda ninguna etiqueta de precio', () {
      expect(FoodCatalog.etiquetas.contains('economico'), isFalse);
      for (final r in FoodCatalog.recetas) {
        expect(r.etiquetas.contains('economico'), isFalse,
            reason: r.nombre);
      }
    });

    test('las etiquetas son de la lista conocida', () {
      for (final r in FoodCatalog.recetas) {
        for (final e in r.etiquetas) {
          expect(FoodCatalog.etiquetas.contains(e), isTrue,
              reason: '${r.nombre} tiene la etiqueta $e');
        }
      }
    });

    test('lo etiquetado como vegetariano no lleva carne ni pescado', () {
      const animales = [
        'pechuga_pollo', 'muslo_pollo', 'pavo', 'ternera_magra',
        'lomo_cerdo', 'carne_picada', 'salmon', 'merluza', 'bacalao',
        'gambas', 'atun_lata', 'sardinas_lata', 'jamon_serrano',
        'pavo_lonchas',
      ];
      for (final r in FoodCatalog.recetas.where((r) => r.esVegetariana)) {
        for (final i in r.ingredientes) {
          expect(animales.contains(i.foodId), isFalse,
              reason: '${r.nombre} lleva ${i.foodId}');
        }
      }
    });
  });

  // ==========================================================
  //  RECOMENDADOR
  // ==========================================================
  group('RecomendadorRecetas', () {
    test('devuelve como mucho las que le pides', () {
      final r = RecomendadorRecetas.recomendar(
        momento: 'comida',
        kcalRestantes: 700,
        proteinaRestante: 40,
        cuantas: 3,
      );
      expect(r.length, lessThanOrEqualTo(3));
      expect(r, isNotEmpty);
    });

    test('solo propone recetas del momento pedido', () {
      final r = RecomendadorRecetas.recomendar(
        momento: 'desayuno',
        kcalRestantes: 500,
        proteinaRestante: 30,
        cuantas: 5,
      );
      for (final x in r) {
        expect(x.receta.momento, 'desayuno');
      }
    });

    test('vienen ordenadas de mejor a peor puntuación', () {
      final r = RecomendadorRecetas.recomendar(
        momento: 'cena',
        kcalRestantes: 600,
        proteinaRestante: 35,
        cuantas: 6,
      );
      for (var i = 0; i < r.length - 1; i++) {
        expect(r[i].puntuacion, greaterThanOrEqualTo(r[i + 1].puntuacion));
      }
    });

    test('con pocas calorías restantes propone recetas ligeras', () {
      final pocas = RecomendadorRecetas.recomendar(
        momento: 'cena',
        kcalRestantes: 250,
        proteinaRestante: 20,
        cuantas: 3,
      );
      final muchas = RecomendadorRecetas.recomendar(
        momento: 'cena',
        kcalRestantes: 900,
        proteinaRestante: 50,
        cuantas: 3,
      );
      final mediaPocas =
          pocas.map((e) => e.kcal).reduce((a, b) => a + b) / pocas.length;
      final mediaMuchas =
          muchas.map((e) => e.kcal).reduce((a, b) => a + b) / muchas.length;
      expect(mediaPocas, lessThan(mediaMuchas));
    });

    test('si va corto de proteína propone recetas con más proteína', () {
      final conFalta = RecomendadorRecetas.recomendar(
        momento: 'comida',
        kcalRestantes: 700,
        proteinaRestante: 60,
        cuantas: 3,
      );
      final sinFalta = RecomendadorRecetas.recomendar(
        momento: 'comida',
        kcalRestantes: 700,
        proteinaRestante: 3,
        cuantas: 3,
      );
      final a = conFalta.map((e) => e.proteina).reduce((x, y) => x + y);
      final b = sinFalta.map((e) => e.proteina).reduce((x, y) => x + y);
      expect(a, greaterThanOrEqualTo(b));
    });

    test('penaliza lo que acabas de comer', () {
      final sinHistorial = RecomendadorRecetas.recomendar(
        momento: 'comida',
        kcalRestantes: 700,
        proteinaRestante: 40,
        cuantas: 1,
      );
      final favorita = sinHistorial.first.receta.id;

      final conHistorial = RecomendadorRecetas.recomendar(
        momento: 'comida',
        kcalRestantes: 700,
        proteinaRestante: 40,
        historial: [favorita],
        cuantas: 1,
      );
      expect(conHistorial.first.receta.id, isNot(favorita));
    });

    test('respeta las exclusiones', () {
      final r = RecomendadorRecetas.recomendar(
        momento: 'comida',
        kcalRestantes: 700,
        proteinaRestante: 40,
        excluirEtiquetas: const ['vegetariano'],
        cuantas: 10,
      );
      for (final x in r) {
        expect(x.receta.esVegetariana, isFalse);
      }
    });

    test('la puntuación se queda dentro de 0 y 100', () {
      final r = RecomendadorRecetas.recomendar(
        momento: 'comida',
        kcalRestantes: 700,
        proteinaRestante: 40,
        cuantas: 20,
      );
      for (final x in r) {
        expect(x.puntuacion, greaterThanOrEqualTo(0));
        expect(x.puntuacion, lessThanOrEqualTo(100));
      }
    });

    test('siempre da un motivo que enseñar al usuario', () {
      final r = RecomendadorRecetas.recomendar(
        momento: 'desayuno',
        kcalRestantes: 450,
        proteinaRestante: 30,
        cuantas: 3,
      );
      for (final x in r) {
        expect(x.motivoPrincipal, isNotEmpty);
      }
    });

    test('el momento se deduce de la hora', () {
      expect(RecomendadorRecetas.momentoAhora(DateTime(2026, 8, 26, 8)),
          'desayuno');
      expect(RecomendadorRecetas.momentoAhora(DateTime(2026, 8, 26, 14)),
          'comida');
      expect(RecomendadorRecetas.momentoAhora(DateTime(2026, 8, 26, 18)),
          'snack');
      expect(RecomendadorRecetas.momentoAhora(DateTime(2026, 8, 26, 22)),
          'cena');
    });
  });

  // ==========================================================
  //  DESPENSA
  // ==========================================================
  group('Despensa', () {
    const miArroz = FoodItem(
      id: 'off_123',
      nombre: 'Arroz redondo',
      categoria: 'Hidratos',
      kcal100: 360,
      proteina100: 7.5,
      carbos100: 79,
      grasa100: 0.7,
      formato: '1 kg',
      gramosFormato: 1000,
      marca: 'Hacendado',
      origen: 'openfoodfacts',
    );

    test('sin asignar devuelve el ingrediente genérico', () {
      const d = Despensa.vacia();
      final generico = FoodCatalog.porId('arroz');
      expect(d.resolver('arroz', generico)?.id, 'arroz');
    });

    test('con producto asignado devuelve el del usuario', () {
      const d = Despensa({'arroz': miArroz});
      final generico = FoodCatalog.porId('arroz');
      expect(d.resolver('arroz', generico)?.id, 'off_123');
      expect(d.tiene('arroz'), isTrue);
      expect(d.tiene('pasta'), isFalse);
    });

    test('el nombre completo incluye la marca', () {
      expect(miArroz.nombreCompleto, 'Arroz redondo · Hacendado');
    });
  });

  // ==========================================================
  //  OBJETIVO CALORICO: MIFFLIN-ST JEOR
  // ==========================================================
  group('Constante de Mifflin-St Jeor segun el sexo', () {
    test('usa los valores de la formula original para hombre y mujer', () {
      expect(UserPreferences.constanteMifflin('hombre'), 5);
      expect(UserPreferences.constanteMifflin('mujer'), -161);
    });

    test('quien no lo indica recibe el punto medio exacto', () {
      final medio = UserPreferences.constanteMifflin('no_indicado');
      expect(medio, -78);
      // Equidistante de ambos extremos: es lo que justifica la eleccion.
      expect(UserPreferences.constanteMifflin('hombre') - medio,
          medio - UserPreferences.constanteMifflin('mujer'));
    });

    test('un valor desconocido no se confunde con hombre', () {
      // Antes la formula era "sexo == mujer ? -161 : 5", de modo que
      // cualquier valor inesperado recibia en silencio el calculo masculino.
      expect(UserPreferences.constanteMifflin('otro'),
          isNot(UserPreferences.constanteMifflin('hombre')));
      expect(UserPreferences.constanteMifflin('otro'), -78);
    });

    test('marca como aproximada la estimacion sin sexo declarado', () {
      expect(UserPreferences.esEstimacionAproximada('hombre'), isFalse);
      expect(UserPreferences.esEstimacionAproximada('mujer'), isFalse);
      expect(UserPreferences.esEstimacionAproximada('no_indicado'), isTrue);
      expect(UserPreferences.esEstimacionAproximada(null), isTrue);
    });
  });

  group('Calculo del objetivo calorico', () {
    // Persona de referencia: 70 kg, 175 cm, 25 anos, sedentario, mantener.
    int kcal(String sexo) => UserPreferences.calcularCalorias(
          pesoKg: 70,
          alturaCm: 175,
          edad: 25,
          sexo: sexo,
          objetivo: 'mantener',
          actividad: 'sedentario',
        );

    test('el resultado no declarado queda entre hombre y mujer', () {
      expect(kcal('no_indicado'), lessThan(kcal('hombre')));
      expect(kcal('no_indicado'), greaterThan(kcal('mujer')));
    });

    test('la diferencia con cada extremo es la misma', () {
      expect(kcal('hombre') - kcal('no_indicado'),
          kcal('no_indicado') - kcal('mujer'));
    });

    test('el objetivo de perder resta y el de ganar suma', () {
      int con(String obj) => UserPreferences.calcularCalorias(
            pesoKg: 70, alturaCm: 175, edad: 25, sexo: 'no_indicado',
            objetivo: obj, actividad: 'sedentario',
          );
      expect(con('perder'), con('mantener') - 400);
      expect(con('ganar'), con('mantener') + 350);
    });
  });
}
