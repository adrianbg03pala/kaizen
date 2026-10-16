// Plantillas de reparto semanal para la generacion de rutinas.
//
// Cada dia es una lista de bloques (musculo, numero de ejercicios). El
// reparto sigue divisiones clasicas de gimnasio: nunca un musculo grande con
// un solo ejercicio y separacion entre dias que comparten patron de
// movimiento.
//
// OJO con la frecuencia. Solo la plantilla de seis dias trabaja cada grupo
// dos veces por semana; las de tres, cuatro, cinco y siete lo hacen una sola
// vez (salvo biceps y triceps en la de cinco, y hombros y triceps en la de
// siete). La evidencia recomienda dos o mas estimulos semanales por grupo,
// asi que esto es una limitacion conocida, declarada en el apartado 7.5.1 de
// la memoria y recogida entre las lineas de trabajo futuras. Se arreglaria
// cambiando solo estas listas, sin tocar el motor.

/// Con poco material no se puede hacer una rutina dividida: no hay
/// suficientes ejercicios por grupo muscular. Un entrenador, en ese caso,
/// manda cuerpo completo. Esta plantilla es la que se usa entonces.
List<Dia> plantillaCuerpoCompleto(int numDias) {
    const base = [
      Dia('Cuerpo completo A', [
        Bloque('cuadriceps', 2),
        Bloque('pecho', 2),
        Bloque('espalda_dorsal', 2),
        Bloque('core', 2),
      ]),
      Dia('Cuerpo completo B', [
        Bloque('isquiotibiales', 2),
        Bloque('glúteos', 2),
        Bloque('hombros', 2),
        Bloque('triceps', 2),
        Bloque('oblicuos', 1),
      ]),
      Dia('Cuerpo completo C', [
        Bloque('cuadriceps', 2),
        Bloque('espalda_dorsal', 2),
        Bloque('pecho', 1),
        Bloque('pantorrillas', 2),
        Bloque('core', 2),
      ]),
      Dia('Tren superior', [
        Bloque('pecho', 2),
        Bloque('espalda_dorsal', 2),
        Bloque('hombros', 2),
        Bloque('triceps', 2),
      ]),
      Dia('Tren inferior y core', [
        Bloque('cuadriceps', 2),
        Bloque('isquiotibiales', 2),
        Bloque('glúteos', 2),
        Bloque('core', 2),
        Bloque('oblicuos', 1),
      ]),
      Dia('Cuerpo completo D', [
        Bloque('espalda_dorsal', 2),
        Bloque('cuadriceps', 2),
        Bloque('pecho', 2),
        Bloque('pantorrillas', 1),
      ]),
      Dia('Core y movilidad', [
        Bloque('core', 3),
        Bloque('oblicuos', 2),
        Bloque('espalda_baja', 2),
      ]),
    ];
    return base.take(numDias.clamp(3, 7)).toList();
}

List<Dia> plantillaDividida(int numDias) {
    switch (numDias) {
      case 3:
        return const [
          Dia('Empuje', [
            Bloque('pecho', 3),
            Bloque('hombros', 2),
            Bloque('triceps', 2),
          ]),
          Dia('Tirón', [
            Bloque('espalda_dorsal', 3),
            Bloque('biceps', 2),
            Bloque('trapecio', 1),
          ]),
          Dia('Pierna y core', [
            Bloque('cuadriceps', 3),
            Bloque('isquiotibiales', 2),
            Bloque('glúteos', 1),
            Bloque('pantorrillas', 1),
            Bloque('core', 1),
          ]),
        ];

      case 4:
        return const [
          Dia('Pecho y tríceps', [
            Bloque('pecho', 4),
            Bloque('triceps', 3),
          ]),
          Dia('Espalda y bíceps', [
            Bloque('espalda_dorsal', 4),
            Bloque('biceps', 3),
          ]),
          Dia('Pierna', [
            Bloque('cuadriceps', 3),
            Bloque('isquiotibiales', 2),
            Bloque('glúteos', 2),
            Bloque('pantorrillas', 1),
          ]),
          Dia('Hombro y core', [
            Bloque('hombros', 4),
            Bloque('trapecio', 1),
            Bloque('core', 2),
          ]),
        ];

      case 5:
        return const [
          Dia('Pecho', [
            Bloque('pecho', 4),
            Bloque('triceps', 2),
          ]),
          Dia('Espalda', [
            Bloque('espalda_dorsal', 4),
            Bloque('trapecio', 1),
            Bloque('biceps', 2),
          ]),
          Dia('Pierna', [
            Bloque('cuadriceps', 3),
            Bloque('isquiotibiales', 3),
            Bloque('glúteos', 2),
            Bloque('pantorrillas', 1),
          ]),
          Dia('Hombro', [
            Bloque('hombros', 4),
            Bloque('core', 2),
          ]),
          Dia('Brazo', [
            Bloque('biceps', 3),
            Bloque('triceps', 3),
            Bloque('antebrazo', 1),
          ]),
        ];

      case 6:
        return const [
          Dia('Empuje A', [
            Bloque('pecho', 3),
            Bloque('hombros', 2),
            Bloque('triceps', 2),
          ]),
          Dia('Tirón A', [
            Bloque('espalda_dorsal', 3),
            Bloque('biceps', 2),
            Bloque('trapecio', 1),
          ]),
          Dia('Pierna A', [
            Bloque('cuadriceps', 3),
            Bloque('isquiotibiales', 2),
            Bloque('pantorrillas', 1),
          ]),
          Dia('Empuje B', [
            Bloque('hombros', 3),
            Bloque('pecho', 2),
            Bloque('triceps', 2),
          ]),
          Dia('Tirón B', [
            Bloque('espalda_dorsal', 3),
            Bloque('biceps', 2),
            Bloque('espalda_baja', 1),
          ]),
          Dia('Pierna B', [
            Bloque('isquiotibiales', 2),
            Bloque('glúteos', 2),
            Bloque('cuadriceps', 2),
            Bloque('core', 2),
          ]),
        ];

      default: // 7
        return const [
          Dia('Pecho', [Bloque('pecho', 4), Bloque('triceps', 2)]),
          Dia('Espalda', [
            Bloque('espalda_dorsal', 4),
            Bloque('trapecio', 1),
          ]),
          Dia('Pierna', [
            Bloque('cuadriceps', 3),
            Bloque('isquiotibiales', 2),
            Bloque('glúteos', 2),
          ]),
          Dia('Hombro', [Bloque('hombros', 4), Bloque('trapecio', 1)]),
          Dia('Brazo', [
            Bloque('biceps', 3),
            Bloque('triceps', 3),
            Bloque('antebrazo', 1),
          ]),
          Dia('Core y gemelo', [
            Bloque('core', 3),
            Bloque('oblicuos', 2),
            Bloque('pantorrillas', 2),
          ]),
          Dia('Puntos débiles', [
            Bloque('espalda_baja', 2),
            Bloque('glúteos', 2),
            Bloque('hombros', 2),
          ]),
        ];
    }
}

// ==========================================================
//  ESTRUCTURAS INTERNAS DE LA PLANTILLA
// ==========================================================
class Bloque {
final String musculo;
final int cantidad;
const Bloque(this.musculo, this.cantidad);
}

class Dia {
final String nombre;
final List<Bloque> bloques;
const Dia(this.nombre, this.bloques);
}
