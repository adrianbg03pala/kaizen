# -*- coding: utf-8 -*-
"""
Genera el catálogo de ejercicios enriquecido para KAIZEN.

Toma ejercicios_completos.json (95 ejercicios) y produce
ejercicios_catalogo.json con:

  · Campos nuevos en todos:
      patron      -> patrón de movimiento (para ordenar la sesión)
      tipo        -> compuesto | aislamiento
      entorno     -> gimnasio | casa | ambos
      prioridad   -> 1 principal · 2 secundario · 3 accesorio

  · Correcciones de músculos mal asignados
  · 45 ejercicios nuevos para tapar los huecos del catálogo
"""

import json
import io

ORIGEN = 'ejercicios_completos.json'
DESTINO = 'ejercicios_catalogo.json'

# ==========================================================
#  CLASIFICACIÓN DE LOS 95 EXISTENTES
#  id: (patron, tipo, entorno, prioridad)
# ==========================================================
CLASIF = {
    # ---------------- PECHO ----------------
    'gym_pecho_001': ('empuje_horizontal', 'compuesto', 'gimnasio', 1),
    'gym_pecho_002': ('empuje_horizontal', 'compuesto', 'gimnasio', 1),
    'gym_pecho_003': ('empuje_horizontal', 'compuesto', 'gimnasio', 2),
    'gym_pecho_004': ('empuje_horizontal', 'compuesto', 'gimnasio', 1),
    'gym_pecho_005': ('empuje_horizontal', 'compuesto', 'gimnasio', 1),
    'gym_pecho_006': ('aislamiento_pecho', 'aislamiento', 'gimnasio', 3),
    'gym_pecho_007': ('aislamiento_pecho', 'aislamiento', 'gimnasio', 3),
    'gym_pecho_008': ('empuje_horizontal', 'compuesto', 'casa', 2),
    'gym_pecho_009': ('empuje_horizontal', 'compuesto', 'ambos', 3),
    'gym_pecho_010': ('aislamiento_pecho', 'aislamiento', 'gimnasio', 2),
    'gym_pecho_011': ('empuje_horizontal', 'compuesto', 'gimnasio', 2),
    'gym_pecho_012': ('empuje_vertical', 'compuesto', 'gimnasio', 2),
    'gym_pecho_013': ('aislamiento_pecho', 'aislamiento', 'gimnasio', 3),
    'gym_pecho_014': ('empuje_horizontal', 'compuesto', 'gimnasio', 3),
    'gym_pecho_015': ('aislamiento_pecho', 'aislamiento', 'gimnasio', 3),

    # ---------------- ESPALDA ----------------
    'gym_espalda_001': ('tiron_vertical', 'compuesto', 'gimnasio', 1),
    'gym_espalda_002': ('tiron_vertical', 'compuesto', 'gimnasio', 2),
    'gym_espalda_003': ('tiron_vertical', 'compuesto', 'gimnasio', 2),
    'gym_espalda_004': ('tiron_horizontal', 'compuesto', 'gimnasio', 1),
    'gym_espalda_005': ('tiron_horizontal', 'compuesto', 'gimnasio', 2),
    'gym_espalda_006': ('tiron_vertical', 'compuesto', 'ambos', 1),
    'gym_espalda_007': ('tiron_vertical', 'compuesto', 'ambos', 2),
    'gym_espalda_008': ('tiron_horizontal', 'compuesto', 'gimnasio', 1),
    'gym_espalda_009': ('tiron_horizontal', 'compuesto', 'gimnasio', 2),
    'gym_espalda_010': ('tiron_horizontal', 'compuesto', 'gimnasio', 1),
    'gym_espalda_011': ('tiron_horizontal', 'compuesto', 'gimnasio', 1),
    'gym_espalda_012': ('tiron_horizontal', 'aislamiento', 'gimnasio', 3),
    'gym_espalda_013': ('hombro_posterior', 'aislamiento', 'gimnasio', 2),
    'gym_espalda_014': ('tiron_horizontal', 'compuesto', 'gimnasio', 2),
    'gym_espalda_015': ('trapecio', 'aislamiento', 'gimnasio', 3),
    'gym_espalda_016': ('trapecio', 'aislamiento', 'gimnasio', 3),
    'gym_espalda_017': ('tiron_horizontal', 'compuesto', 'gimnasio', 2),
    'gym_espalda_018': ('cadera', 'compuesto', 'gimnasio', 1),

    # ---------------- HOMBROS ----------------
    'gym_hombros_001': ('empuje_vertical', 'compuesto', 'gimnasio', 1),
    'gym_hombros_002': ('empuje_vertical', 'compuesto', 'gimnasio', 1),
    'gym_hombros_003': ('hombro_lateral', 'aislamiento', 'gimnasio', 2),
    'gym_hombros_004': ('hombro_anterior', 'aislamiento', 'gimnasio', 3),
    'gym_hombros_005': ('hombro_posterior', 'aislamiento', 'gimnasio', 2),
    'gym_hombros_006': ('empuje_vertical', 'compuesto', 'gimnasio', 2),
    'gym_hombros_007': ('rotador', 'aislamiento', 'gimnasio', 3),
    'gym_hombros_008': ('rotador', 'aislamiento', 'gimnasio', 3),
    'gym_hombros_009': ('hombro_lateral', 'aislamiento', 'gimnasio', 2),
    'gym_hombros_010': ('tiron_vertical', 'compuesto', 'gimnasio', 3),
    'gym_hombros_011': ('tiron_vertical', 'compuesto', 'gimnasio', 3),
    'gym_hombros_012': ('hombro_posterior', 'aislamiento', 'gimnasio', 2),

    # ---------------- BÍCEPS ----------------
    'gym_biceps_001': ('biceps', 'aislamiento', 'gimnasio', 1),
    'gym_biceps_002': ('biceps', 'aislamiento', 'gimnasio', 1),
    'gym_biceps_003': ('biceps', 'aislamiento', 'gimnasio', 2),
    'gym_biceps_004': ('biceps', 'aislamiento', 'gimnasio', 2),
    'gym_biceps_005': ('biceps', 'aislamiento', 'gimnasio', 3),
    'gym_biceps_006': ('biceps', 'aislamiento', 'gimnasio', 2),
    'gym_biceps_007': ('biceps', 'aislamiento', 'gimnasio', 2),
    'gym_biceps_008': ('biceps', 'aislamiento', 'gimnasio', 1),

    # ---------------- TRÍCEPS ----------------
    'gym_triceps_001': ('triceps', 'aislamiento', 'gimnasio', 1),
    'gym_triceps_002': ('triceps', 'aislamiento', 'gimnasio', 1),
    'gym_triceps_003': ('empuje_vertical', 'compuesto', 'ambos', 2),
    'gym_triceps_004': ('empuje_vertical', 'compuesto', 'gimnasio', 1),
    'gym_triceps_005': ('triceps', 'aislamiento', 'gimnasio', 2),
    'gym_triceps_006': ('triceps', 'aislamiento', 'gimnasio', 1),
    'gym_triceps_007': ('empuje_horizontal', 'compuesto', 'gimnasio', 1),
    'gym_triceps_008': ('triceps', 'aislamiento', 'gimnasio', 2),
    'gym_triceps_009': ('empuje_vertical', 'compuesto', 'gimnasio', 2),
    'gym_triceps_010': ('empuje_vertical', 'compuesto', 'gimnasio', 3),

    # ---------------- PIERNAS ----------------
    'gym_piernas_001': ('rodilla', 'compuesto', 'casa', 2),
    'gym_piernas_002': ('rodilla', 'compuesto', 'gimnasio', 1),
    'gym_piernas_003': ('rodilla', 'compuesto', 'gimnasio', 1),
    'gym_piernas_004': ('rodilla', 'compuesto', 'gimnasio', 1),
    'gym_piernas_005': ('cuadriceps', 'aislamiento', 'gimnasio', 2),
    'gym_piernas_006': ('cadera', 'compuesto', 'gimnasio', 1),
    'gym_piernas_007': ('cadera', 'compuesto', 'gimnasio', 1),
    'gym_piernas_008': ('cadera', 'compuesto', 'gimnasio', 1),
    'gym_piernas_009': ('gluteo', 'aislamiento', 'casa', 3),
    'gym_piernas_010': ('rodilla', 'compuesto', 'ambos', 1),
    'gym_piernas_011': ('isquios', 'aislamiento', 'gimnasio', 1),
    'gym_piernas_012': ('isquios', 'aislamiento', 'gimnasio', 1),
    'gym_piernas_013': ('rodilla', 'compuesto', 'casa', 2),
    'gym_piernas_014': ('rodilla', 'compuesto', 'gimnasio', 1),
    'gym_piernas_015': ('rodilla', 'compuesto', 'gimnasio', 1),
    'gym_piernas_016': ('rodilla', 'compuesto', 'gimnasio', 2),
    'gym_piernas_017': ('rodilla', 'compuesto', 'gimnasio', 3),
    'gym_piernas_018': ('aductor', 'aislamiento', 'gimnasio', 3),
    'gym_piernas_019': ('abductor', 'aislamiento', 'gimnasio', 3),
    'gym_piernas_020': ('rodilla', 'compuesto', 'casa', 3),

    # ---------------- PANTORRILLAS ----------------
    'gym_pantorrillas_001': ('gemelo', 'aislamiento', 'casa', 2),
    'gym_pantorrillas_002': ('gemelo', 'aislamiento', 'gimnasio', 1),
    'gym_pantorrillas_003': ('gemelo', 'aislamiento', 'gimnasio', 1),

    # ---------------- CORE ----------------
    'gym_core_001': ('core', 'aislamiento', 'ambos', 1),
    'gym_core_002': ('core', 'aislamiento', 'ambos', 2),
    'gym_core_003': ('core', 'aislamiento', 'casa', 2),
    'gym_core_004': ('oblicuo', 'aislamiento', 'ambos', 2),
    'gym_core_005': ('core', 'compuesto', 'casa', 3),
    'gym_core_006': ('core', 'aislamiento', 'gimnasio', 1),
    'gym_core_007': ('core', 'aislamiento', 'gimnasio', 2),
    'gym_core_008': ('core', 'aislamiento', 'ambos', 1),
    'gym_core_009': ('core', 'aislamiento', 'gimnasio', 1),
}

# ==========================================================
#  CORRECCIONES: músculos mal asignados en el original
# ==========================================================
CORRECCIONES = {
    # El peso muerto rumano es el mejor ejercicio de femoral que hay;
    # estaba catalogado solo como lumbar.
    'gym_espalda_018': {
        'musculos': ['isquiotibiales'],
        'musculosSecundarios': ['glúteos', 'espalda_baja'],
    },
    'gym_piernas_006': {
        'musculos': ['glúteos', 'isquiotibiales'],
        'musculosSecundarios': ['espalda_baja', 'cuadriceps'],
    },
    'gym_piernas_007': {
        'musculos': ['glúteos', 'isquiotibiales'],
        'musculosSecundarios': ['espalda_baja', 'trapecio'],
    },
}


def nuevo(id_, nombre, desc, musculos, sec, equipo, dif, instr,
          reps, series, patron, tipo, entorno, prio):
    return {
        'id': id_,
        'nombre': nombre,
        'descripcion': desc,
        'categoriaId': 'gym',
        'musculos': musculos,
        'musculosSecundarios': sec,
        'equipamiento': equipo,
        'dificultad': dif,
        'instrucciones': instr,
        'repBase': reps,
        'seriesBase': series,
        'patron': patron,
        'tipo': tipo,
        'entorno': entorno,
        'prioridad': prio,
    }


# ==========================================================
#  EJERCICIOS NUEVOS
# ==========================================================
NUEVOS = [
    # ---------- ISQUIOTIBIALES (el hueco más grave) ----------
    nuevo('gym_isquios_001', 'Peso Muerto Rumano con Mancuernas',
          'Bisagra de cadera con mancuernas, tensión constante en el femoral',
          ['isquiotibiales'], ['glúteos', 'espalda_baja'],
          ['mancuernas'], 'principiante',
          '1. De pie con una mancuerna en cada mano frente a los muslos\n'
          '2. Rodillas ligeramente flexionadas y fijas\n'
          '3. Lleva la cadera atrás bajando las mancuernas pegadas a la pierna\n'
          '4. Baja hasta notar tirón en la parte trasera del muslo\n'
          '5. Sube apretando los glúteos', 10, 4,
          'cadera', 'compuesto', 'gimnasio', 1),

    nuevo('gym_isquios_002', 'Buenos Días',
          'Bisagra de cadera con barra en la espalda',
          ['isquiotibiales'], ['espalda_baja', 'glúteos'],
          ['barra'], 'intermedio',
          '1. Coloca la barra sobre los trapecios como en sentadilla\n'
          '2. Rodillas ligeramente flexionadas\n'
          '3. Inclina el torso hacia delante llevando la cadera atrás\n'
          '4. Baja hasta que el torso quede casi paralelo al suelo\n'
          '5. Vuelve apretando glúteos. Usa poco peso al principio', 10, 3,
          'cadera', 'compuesto', 'gimnasio', 2),

    nuevo('gym_isquios_003', 'Curl Nórdico',
          'Flexión de rodilla frenando el descenso con el femoral',
          ['isquiotibiales'], [],
          [], 'avanzado',
          '1. De rodillas con los tobillos sujetos por un compañero o bajo un soporte\n'
          '2. Mantén el cuerpo recto desde rodillas a hombros\n'
          '3. Déjate caer hacia delante lo más lento que puedas\n'
          '4. Amortigua con las manos al final\n'
          '5. Empuja para volver arriba', 6, 3,
          'isquios', 'compuesto', 'casa', 2),

    nuevo('gym_isquios_004', 'Peso Muerto a Una Pierna',
          'Bisagra de cadera unilateral, trabaja también el equilibrio',
          ['isquiotibiales'], ['glúteos', 'core'],
          ['mancuerna'], 'intermedio',
          '1. De pie sobre una pierna con la mancuerna en la mano contraria\n'
          '2. Baja el torso mientras la pierna libre sube hacia atrás\n'
          '3. Mantén la espalda recta y la cadera nivelada\n'
          '4. Baja hasta que el torso esté paralelo al suelo\n'
          '5. Vuelve controlando. Cambia de pierna', 10, 3,
          'cadera', 'compuesto', 'gimnasio', 2),

    nuevo('gym_isquios_005', 'Peso Muerto Sumo',
          'Peso muerto con piernas abiertas, más aductor y glúteo',
          ['isquiotibiales', 'glúteos'], ['aductores', 'cuadriceps'],
          ['barra'], 'intermedio',
          '1. Colócate con los pies muy abiertos y las puntas hacia fuera\n'
          '2. Agarra la barra por dentro de las rodillas\n'
          '3. Pecho arriba y espalda recta\n'
          '4. Empuja el suelo con los pies para levantar\n'
          '5. Baja controlando', 8, 4,
          'cadera', 'compuesto', 'gimnasio', 1),

    nuevo('gym_isquios_006', 'Curl Femoral de Pie en Polea',
          'Aislamiento del femoral una pierna cada vez',
          ['isquiotibiales'], [],
          ['polea'], 'principiante',
          '1. Sujeta la tobillera de la polea baja en un tobillo\n'
          '2. Agárrate a la máquina para estabilizarte\n'
          '3. Flexiona la rodilla llevando el talón al glúteo\n'
          '4. Aprieta arriba un segundo\n'
          '5. Baja despacio', 12, 3,
          'isquios', 'aislamiento', 'gimnasio', 2),

    nuevo('gym_isquios_007', 'Puente de Glúteos',
          'Extensión de cadera tumbado, sin material',
          ['glúteos'], ['isquiotibiales', 'core'],
          [], 'principiante',
          '1. Túmbate boca arriba con las rodillas flexionadas\n'
          '2. Pies apoyados a la anchura de la cadera\n'
          '3. Empuja con los talones y sube la cadera\n'
          '4. Aprieta los glúteos arriba dos segundos\n'
          '5. Baja sin llegar a tocar el suelo', 15, 3,
          'cadera', 'compuesto', 'casa', 2),

    nuevo('gym_isquios_008', 'Hip Thrust a Una Pierna',
          'Empuje de cadera unilateral con el hombro apoyado',
          ['glúteos'], ['isquiotibiales'],
          ['banco'], 'intermedio',
          '1. Apoya la espalda alta en un banco\n'
          '2. Un pie en el suelo, la otra pierna levantada\n'
          '3. Empuja con el talón subiendo la cadera\n'
          '4. Aprieta el glúteo arriba\n'
          '5. Baja controlando y cambia de pierna', 12, 3,
          'cadera', 'compuesto', 'ambos', 2),

    # ---------- PANTORRILLAS ----------
    nuevo('gym_pantorrillas_004', 'Elevación de Talones en Prensa',
          'Gemelo con carga alta en la máquina de prensa',
          ['pantorrillas'], [],
          ['maquina_prensa'], 'principiante',
          '1. Siéntate en la prensa y apoya solo las puntas de los pies\n'
          '2. Baja los talones todo lo que puedas\n'
          '3. Empuja con las puntas hasta la máxima extensión\n'
          '4. Aprieta arriba un segundo\n'
          '5. Baja despacio', 15, 4,
          'gemelo', 'aislamiento', 'gimnasio', 1),

    nuevo('gym_pantorrillas_005', 'Elevación de Talones a Una Pierna',
          'Gemelo unilateral, más rango y más intensidad',
          ['pantorrillas'], [],
          [], 'principiante',
          '1. De pie sobre un escalón con una sola pierna\n'
          '2. Sujétate a una pared para el equilibrio\n'
          '3. Baja el talón por debajo del escalón\n'
          '4. Sube hasta ponerte de puntillas\n'
          '5. Cambia de pierna', 15, 3,
          'gemelo', 'aislamiento', 'casa', 2),

    nuevo('gym_pantorrillas_006', 'Elevación de Talones con Mancuernas',
          'Gemelo de pie con mancuernas en las manos',
          ['pantorrillas'], [],
          ['mancuernas'], 'principiante',
          '1. De pie con una mancuerna en cada mano\n'
          '2. Puntas de los pies sobre un disco o escalón\n'
          '3. Baja los talones al máximo\n'
          '4. Sube de puntillas apretando\n'
          '5. Controla la bajada', 15, 3,
          'gemelo', 'aislamiento', 'gimnasio', 2),

    # ---------- OBLICUOS ----------
    nuevo('gym_oblicuos_001', 'Bicicleta Abdominal',
          'Rotación alterna tumbado, muy exigente para el oblicuo',
          ['oblicuos', 'core'], [],
          [], 'principiante',
          '1. Túmbate boca arriba con las manos en la nuca\n'
          '2. Eleva los hombros y las piernas\n'
          '3. Lleva el codo derecho a la rodilla izquierda\n'
          '4. Alterna en un movimiento continuo de pedaleo\n'
          '5. No tires del cuello con las manos', 20, 3,
          'oblicuo', 'aislamiento', 'casa', 1),

    nuevo('gym_oblicuos_002', 'Leñador en Polea',
          'Rotación de tronco en diagonal contra la polea',
          ['oblicuos'], ['core'],
          ['polea', 'cuerda'], 'intermedio',
          '1. Coloca la polea arriba y agarra el asa con las dos manos\n'
          '2. De lado a la máquina, brazos estirados\n'
          '3. Tira en diagonal hacia la cadera contraria\n'
          '4. Gira desde el tronco, no desde los brazos\n'
          '5. Vuelve controlando y cambia de lado', 12, 3,
          'oblicuo', 'aislamiento', 'gimnasio', 1),

    nuevo('gym_oblicuos_003', 'Inclinación Lateral con Mancuerna',
          'Flexión lateral de tronco con peso a un lado',
          ['oblicuos'], [],
          ['mancuerna'], 'principiante',
          '1. De pie con una mancuerna en una mano\n'
          '2. La otra mano en la nuca\n'
          '3. Inclínate hacia el lado de la mancuerna\n'
          '4. Vuelve al centro apretando el costado contrario\n'
          '5. Termina la serie y cambia de lado', 15, 3,
          'oblicuo', 'aislamiento', 'gimnasio', 2),

    nuevo('gym_oblicuos_004', 'Plancha con Rotación de Cadera',
          'Plancha frontal tocando el suelo con la cadera alternando',
          ['oblicuos', 'core'], [],
          [], 'intermedio',
          '1. Colócate en plancha sobre los antebrazos\n'
          '2. Gira la cadera hasta casi rozar el suelo con un lado\n'
          '3. Vuelve al centro\n'
          '4. Repite al otro lado\n'
          '5. Mantén los hombros quietos', 16, 3,
          'oblicuo', 'aislamiento', 'casa', 2),

    # ---------- ANTEBRAZO ----------
    nuevo('gym_antebrazo_001', 'Curl de Muñeca con Barra',
          'Flexión de muñeca sentado, cara interna del antebrazo',
          ['antebrazo'], [],
          ['barra', 'banco'], 'principiante',
          '1. Siéntate y apoya los antebrazos en los muslos\n'
          '2. Palmas hacia arriba, muñecas fuera de la rodilla\n'
          '3. Deja bajar la barra abriendo los dedos\n'
          '4. Cierra y sube flexionando solo la muñeca\n'
          '5. Movimiento corto y controlado', 15, 3,
          'antebrazo', 'aislamiento', 'gimnasio', 2),

    nuevo('gym_antebrazo_002', 'Curl de Muñeca Inverso',
          'Extensión de muñeca, cara externa del antebrazo',
          ['antebrazo'], [],
          ['barra', 'banco'], 'principiante',
          '1. Igual que el curl de muñeca pero con las palmas hacia abajo\n'
          '2. Antebrazos apoyados en los muslos\n'
          '3. Baja la barra dejando caer la muñeca\n'
          '4. Sube el dorso de la mano hacia ti\n'
          '5. Usa poco peso, es un músculo pequeño', 15, 3,
          'antebrazo', 'aislamiento', 'gimnasio', 3),

    nuevo('gym_antebrazo_003', 'Paseo del Granjero',
          'Caminar con peso máximo en las manos, agarre y core',
          ['antebrazo'], ['trapecio', 'core'],
          ['mancuernas'], 'principiante',
          '1. Coge una mancuerna pesada en cada mano\n'
          '2. Ponte recto, hombros atrás y pecho arriba\n'
          '3. Camina con pasos cortos y firmes\n'
          '4. Aguanta hasta que el agarre falle\n'
          '5. Deja las mancuernas con control', 40, 3,
          'antebrazo', 'compuesto', 'gimnasio', 2),

    nuevo('gym_antebrazo_004', 'Curl Inverso con Barra',
          'Curl con agarre prono, braquial y antebrazo',
          ['antebrazo', 'biceps'], [],
          ['barra'], 'principiante',
          '1. Agarra la barra con las palmas hacia abajo\n'
          '2. Codos pegados al cuerpo\n'
          '3. Sube la barra flexionando los codos\n'
          '4. Aprieta arriba\n'
          '5. Baja despacio', 12, 3,
          'antebrazo', 'aislamiento', 'gimnasio', 2),

    # ---------- ADUCTORES / ABDUCTORES ----------
    nuevo('gym_aductores_001', 'Sentadilla Sumo con Mancuerna',
          'Sentadilla abierta que carga el aductor',
          ['aductores', 'cuadriceps'], ['glúteos'],
          ['mancuerna'], 'principiante',
          '1. Pies muy abiertos y puntas hacia fuera\n'
          '2. Sujeta una mancuerna con las dos manos entre las piernas\n'
          '3. Baja manteniendo la espalda recta\n'
          '4. Las rodillas siguen la dirección de las puntas\n'
          '5. Sube empujando con los talones', 12, 3,
          'aductor', 'compuesto', 'gimnasio', 1),

    nuevo('gym_aductores_002', 'Zancada Lateral',
          'Desplazamiento lateral con carga en el aductor',
          ['aductores'], ['cuadriceps', 'glúteos'],
          [], 'principiante',
          '1. De pie con los pies juntos\n'
          '2. Da un paso largo hacia el lado\n'
          '3. Flexiona esa pierna manteniendo la otra estirada\n'
          '4. Baja hasta notar estiramiento en la ingle\n'
          '5. Empuja para volver al centro', 12, 3,
          'aductor', 'compuesto', 'casa', 2),

    nuevo('gym_abductores_001', 'Abducción de Cadera en Polea',
          'Separación de pierna contra la resistencia de la polea',
          ['abductores'], ['glúteos'],
          ['polea'], 'principiante',
          '1. Sujeta la tobillera de la polea baja al tobillo externo\n'
          '2. Agárrate a la máquina\n'
          '3. Separa la pierna hacia fuera sin girar la cadera\n'
          '4. Aprieta arriba\n'
          '5. Vuelve despacio', 15, 3,
          'abductor', 'aislamiento', 'gimnasio', 2),

    nuevo('gym_abductores_002', 'Elevación Lateral de Pierna',
          'Abductor tumbado de lado, sin material',
          ['abductores'], ['glúteos'],
          [], 'principiante',
          '1. Túmbate de lado con el cuerpo alineado\n'
          '2. Apoya la cabeza en el brazo de abajo\n'
          '3. Sube la pierna de arriba sin girar la cadera\n'
          '4. Aguanta un segundo arriba\n'
          '5. Baja sin apoyar y repite', 20, 3,
          'abductor', 'aislamiento', 'casa', 2),

    # ---------- ESPALDA BAJA ----------
    nuevo('gym_lumbar_001', 'Hiperextensiones',
          'Extensión de tronco en el banco romano',
          ['espalda_baja'], ['glúteos', 'isquiotibiales'],
          ['banco'], 'principiante',
          '1. Colócate en el banco con la cadera apoyada\n'
          '2. Cruza los brazos sobre el pecho\n'
          '3. Baja el torso doblando por la cadera\n'
          '4. Sube hasta alinear el cuerpo, sin arquear de más\n'
          '5. Controla todo el recorrido', 15, 3,
          'lumbar', 'aislamiento', 'gimnasio', 1),

    nuevo('gym_lumbar_002', 'Superman',
          'Extensión lumbar tumbado boca abajo',
          ['espalda_baja'], ['glúteos'],
          [], 'principiante',
          '1. Túmbate boca abajo con los brazos estirados al frente\n'
          '2. Sube a la vez brazos, pecho y piernas\n'
          '3. Aguanta dos segundos arriba\n'
          '4. Baja despacio\n'
          '5. Mira al suelo para no forzar el cuello', 15, 3,
          'lumbar', 'aislamiento', 'casa', 2),

    nuevo('gym_lumbar_003', 'Extensión Lumbar en Máquina',
          'Extensión de espalda baja con carga regulable',
          ['espalda_baja'], [],
          ['maquina_espalda'], 'principiante',
          '1. Siéntate y ajusta el respaldo a tu espalda baja\n'
          '2. Cruza los brazos sobre el pecho\n'
          '3. Empuja hacia atrás extendiendo el tronco\n'
          '4. Aprieta al final del recorrido\n'
          '5. Vuelve controlando', 12, 3,
          'lumbar', 'aislamiento', 'gimnasio', 2),

    # ---------- TRAPECIO ----------
    nuevo('gym_trapecio_001', 'Encogimientos en Máquina',
          'Trapecio con recorrido guiado',
          ['trapecio'], [],
          ['maquina_smith'], 'principiante',
          '1. Coloca la barra a la altura de los muslos\n'
          '2. Agárrala con las manos a la anchura de los hombros\n'
          '3. Encoge los hombros hacia las orejas\n'
          '4. Aprieta arriba un segundo\n'
          '5. Baja despacio sin girar los hombros', 15, 3,
          'trapecio', 'aislamiento', 'gimnasio', 2),

    nuevo('gym_trapecio_002', 'Remo al Mentón con Polea',
          'Tirón vertical corto para trapecio y deltoides lateral',
          ['trapecio', 'hombros'], [],
          ['polea', 'barra'], 'intermedio',
          '1. Agarra la barra de la polea baja con las manos juntas\n'
          '2. Tira hacia arriba pegando la barra al cuerpo\n'
          '3. Los codos van por encima de las manos\n'
          '4. Sube hasta el pecho, no hasta la barbilla\n'
          '5. Baja controlando', 12, 3,
          'trapecio', 'compuesto', 'gimnasio', 3),

    # ---------- PESO CORPORAL / CASA ----------
    nuevo('gym_casa_001', 'Flexiones Diamante',
          'Flexiones con las manos juntas, mucho tríceps',
          ['triceps'], ['pecho', 'hombros'],
          [], 'intermedio',
          '1. En posición de flexión, junta las manos formando un rombo\n'
          '2. Baja el pecho hacia las manos\n'
          '3. Mantén los codos cerca del cuerpo\n'
          '4. Empuja hasta estirar los brazos\n'
          '5. Cuerpo recto todo el rato', 12, 3,
          'empuje_horizontal', 'compuesto', 'casa', 1),

    nuevo('gym_casa_002', 'Flexiones Declinadas',
          'Flexiones con los pies elevados, más pecho superior',
          ['pecho'], ['hombros', 'triceps'],
          [], 'intermedio',
          '1. Pon los pies sobre una silla o banco\n'
          '2. Manos en el suelo algo más abiertas que los hombros\n'
          '3. Baja el pecho hasta casi tocar\n'
          '4. Empuja hasta arriba\n'
          '5. No dejes caer la cadera', 12, 3,
          'empuje_horizontal', 'compuesto', 'casa', 2),

    nuevo('gym_casa_003', 'Fondos entre Sillas',
          'Fondos de tríceps usando dos apoyos',
          ['triceps'], ['pecho', 'hombros'],
          [], 'intermedio',
          '1. Apoya las manos en dos sillas firmes a los lados\n'
          '2. Sostén el cuerpo con los brazos estirados\n'
          '3. Baja doblando los codos hacia atrás\n'
          '4. Baja hasta formar 90 grados\n'
          '5. Empuja para subir', 10, 3,
          'empuje_vertical', 'compuesto', 'casa', 2),

    nuevo('gym_casa_004', 'Dominadas Australianas',
          'Remo horizontal con el propio peso bajo una barra baja',
          ['espalda_dorsal'], ['biceps', 'core'],
          [], 'principiante',
          '1. Colócate bajo una barra a la altura de la cadera\n'
          '2. Agárrala y cuelga con el cuerpo recto y los talones apoyados\n'
          '3. Tira llevando el pecho a la barra\n'
          '4. Aprieta las escápulas arriba\n'
          '5. Baja controlando', 12, 3,
          'tiron_horizontal', 'compuesto', 'casa', 1),

    nuevo('gym_casa_005', 'Pike Push Up',
          'Flexión con la cadera alta, trabaja el hombro',
          ['hombros'], ['triceps'],
          [], 'intermedio',
          '1. En posición de flexión, sube la cadera formando una uve invertida\n'
          '2. Baja la cabeza hacia el suelo entre las manos\n'
          '3. Los codos van hacia atrás\n'
          '4. Empuja hasta estirar los brazos\n'
          '5. Cuanto más vertical, más difícil', 10, 3,
          'empuje_vertical', 'compuesto', 'casa', 1),

    nuevo('gym_casa_006', 'Zancadas Caminando',
          'Zancadas avanzando, pierna completa',
          ['cuadriceps', 'glúteos'], ['isquiotibiales'],
          [], 'principiante',
          '1. De pie, da un paso largo hacia delante\n'
          '2. Baja hasta que la rodilla de atrás casi toque el suelo\n'
          '3. Empuja con la pierna de delante para avanzar\n'
          '4. Da el siguiente paso con la otra pierna\n'
          '5. Mantén el torso recto', 20, 3,
          'rodilla', 'compuesto', 'casa', 1),

    nuevo('gym_casa_007', 'Hollow Body Hold',
          'Isométrico de core, base de la gimnasia',
          ['core'], ['oblicuos'],
          [], 'intermedio',
          '1. Túmbate boca arriba con los brazos estirados tras la cabeza\n'
          '2. Pega la zona lumbar al suelo\n'
          '3. Sube ligeramente hombros y piernas\n'
          '4. Forma una banana con el cuerpo\n'
          '5. Aguanta respirando', 30, 3,
          'core', 'aislamiento', 'casa', 2),

    nuevo('gym_casa_008', 'Sentadilla Búlgara sin Peso',
          'Sentadilla a una pierna con el pie trasero elevado',
          ['cuadriceps', 'glúteos'], ['isquiotibiales'],
          [], 'intermedio',
          '1. Pon el empeine de un pie sobre una silla detrás de ti\n'
          '2. La otra pierna un paso por delante\n'
          '3. Baja doblando la rodilla de delante\n'
          '4. Baja hasta 90 grados\n'
          '5. Sube empujando con el talón', 12, 3,
          'rodilla', 'compuesto', 'casa', 1),

    # ---------- COMPUESTOS QUE FALTABAN ----------
    nuevo('gym_extra_001', 'Press Arnold',
          'Press de hombro con giro de muñeca, cubre las tres cabezas',
          ['hombros'], ['triceps'],
          ['mancuernas', 'banco'], 'intermedio',
          '1. Sentado, empieza con las palmas mirando hacia ti a la altura del pecho\n'
          '2. Sube girando las muñecas hasta acabar con las palmas al frente\n'
          '3. Estira sin bloquear los codos\n'
          '4. Baja invirtiendo el giro\n'
          '5. Controla todo el recorrido', 10, 4,
          'empuje_vertical', 'compuesto', 'gimnasio', 1),

    nuevo('gym_extra_002', 'Pullover con Mancuerna',
          'Apertura sobre la cabeza tumbado, dorsal y pecho',
          ['espalda_dorsal', 'pecho'], ['triceps'],
          ['mancuerna', 'banco'], 'intermedio',
          '1. Túmbate en el banco sujetando una mancuerna con las dos manos\n'
          '2. Brazos casi estirados sobre el pecho\n'
          '3. Baja la mancuerna por detrás de la cabeza\n'
          '4. Baja hasta notar el estiramiento del dorsal\n'
          '5. Vuelve al punto de partida', 12, 3,
          'tiron_vertical', 'compuesto', 'gimnasio', 2),

    nuevo('gym_extra_003', 'Jalón con Agarre Neutro',
          'Jalón con las palmas enfrentadas, más dorsal y menos hombro',
          ['espalda_dorsal'], ['biceps'],
          ['maquina_jalon'], 'principiante',
          '1. Coloca el agarre en uve o paralelo\n'
          '2. Siéntate y fija los muslos bajo el rodillo\n'
          '3. Tira llevando el agarre al pecho\n'
          '4. Aprieta las escápulas abajo\n'
          '5. Sube controlando sin soltar la tensión', 12, 4,
          'tiron_vertical', 'compuesto', 'gimnasio', 1),

    nuevo('gym_extra_004', 'Remo Renegado',
          'Remo alterno en posición de plancha',
          ['espalda_dorsal', 'core'], ['biceps'],
          ['mancuernas'], 'avanzado',
          '1. En plancha alta sujetando una mancuerna en cada mano\n'
          '2. Pies algo separados para estabilizar\n'
          '3. Rema una mancuerna hacia la cadera\n'
          '4. Bájala y cambia de brazo\n'
          '5. No dejes que la cadera gire', 10, 3,
          'tiron_horizontal', 'compuesto', 'gimnasio', 3),

    nuevo('gym_extra_005', 'Press Landmine',
          'Press en diagonal con la barra anclada al suelo',
          ['hombros'], ['pecho', 'triceps'],
          ['barra'], 'intermedio',
          '1. Ancla un extremo de la barra en una esquina o soporte\n'
          '2. Sujeta el otro extremo a la altura del hombro\n'
          '3. Empuja hacia arriba y adelante en diagonal\n'
          '4. Estira sin bloquear\n'
          '5. Vuelve controlando', 10, 3,
          'empuje_vertical', 'compuesto', 'gimnasio', 2),

    nuevo('gym_extra_006', 'Extensión de Tríceps sobre la Cabeza en Polea',
          'Tríceps en estiramiento máximo con la polea',
          ['triceps'], [],
          ['polea', 'cuerda'], 'principiante',
          '1. De espaldas a la polea alta con la cuerda tras la cabeza\n'
          '2. Codos apuntando al frente y pegados\n'
          '3. Estira los brazos hacia delante\n'
          '4. Aprieta al final\n'
          '5. Vuelve dejando que el tríceps se estire', 12, 3,
          'triceps', 'aislamiento', 'gimnasio', 1),

    nuevo('gym_extra_007', 'Curl Araña',
          'Curl con el pecho apoyado en banco inclinado',
          ['biceps'], [],
          ['mancuernas', 'banco_inclinado'], 'intermedio',
          '1. Túmbate boca abajo sobre un banco inclinado\n'
          '2. Deja colgar los brazos con las mancuernas\n'
          '3. Sube flexionando los codos sin moverlos\n'
          '4. Aprieta arriba\n'
          '5. Baja hasta estirar del todo', 12, 3,
          'biceps', 'aislamiento', 'gimnasio', 2),

    nuevo('gym_extra_008', 'Sentadilla Goblet',
          'Sentadilla sujetando una mancuerna contra el pecho',
          ['cuadriceps'], ['glúteos', 'core'],
          ['mancuerna'], 'principiante',
          '1. Sujeta una mancuerna vertical contra el pecho\n'
          '2. Pies a la anchura de los hombros\n'
          '3. Baja manteniendo el pecho arriba\n'
          '4. Baja hasta que los muslos queden paralelos\n'
          '5. Sube empujando con los talones', 12, 4,
          'rodilla', 'compuesto', 'gimnasio', 1),

    nuevo('gym_extra_009', 'Elevaciones Laterales en Polea',
          'Deltoides lateral con tensión constante',
          ['hombros'], [],
          ['polea'], 'principiante',
          '1. De lado a la polea baja, agarra el asa con la mano lejana\n'
          '2. Brazo cruzado por delante del cuerpo\n'
          '3. Sube el brazo hacia el lado hasta la altura del hombro\n'
          '4. Aprieta arriba\n'
          '5. Baja despacio', 15, 3,
          'hombro_lateral', 'aislamiento', 'gimnasio', 1),

    nuevo('gym_extra_010', 'Remo con Mancuernas a Dos Manos',
          'Remo bilateral inclinado, mucho volumen de espalda',
          ['espalda_dorsal'], ['biceps', 'trapecio'],
          ['mancuernas'], 'principiante',
          '1. Inclina el torso hacia delante con la espalda recta\n'
          '2. Una mancuerna en cada mano colgando\n'
          '3. Rema llevando los codos hacia atrás\n'
          '4. Aprieta las escápulas\n'
          '5. Baja controlando', 12, 4,
          'tiron_horizontal', 'compuesto', 'gimnasio', 1),
]


def main():
    with io.open(ORIGEN, encoding='utf-8') as f:
        items = json.load(f)

    sin_clasificar = []
    for it in items:
        cid = it['id']

        # correcciones de músculos
        if cid in CORRECCIONES:
            it.update(CORRECCIONES[cid])

        if cid in CLASIF:
            patron, tipo, entorno, prio = CLASIF[cid]
        else:
            sin_clasificar.append(cid)
            patron, tipo, entorno, prio = 'otro', 'aislamiento', 'ambos', 3

        it['patron'] = patron
        it['tipo'] = tipo
        it['entorno'] = entorno
        it['prioridad'] = prio
        it.setdefault('musculosSecundarios', [])

    total = items + NUEVOS

    with io.open(DESTINO, 'w', encoding='utf-8') as f:
        json.dump(total, f, ensure_ascii=False, indent=2)

    # ---------- informe ----------
    import collections
    print('Ejercicios originales :', len(items))
    print('Ejercicios nuevos     :', len(NUEVOS))
    print('TOTAL                 :', len(total))
    if sin_clasificar:
        print('\nSIN CLASIFICAR:', sin_clasificar)

    print('\n--- POR MUSCULO PRINCIPAL ---')
    c = collections.Counter()
    for i in total:
        for m in i['musculos']:
            c[m] += 1
    for m, n in c.most_common():
        marca = '  <-- justo' if n < 6 else ''
        print(f'  {m:18s} {n:3d}{marca}')

    print('\n--- POR ENTORNO ---')
    print(' ', dict(collections.Counter(i['entorno'] for i in total)))
    print('\n--- COMPUESTO vs AISLAMIENTO ---')
    print(' ', dict(collections.Counter(i['tipo'] for i in total)))
    print(f'\nEscrito en {DESTINO}')


if __name__ == '__main__':
    main()
