// Planes de carrera progresivos, parametrizados por nivel y días por semana.
// Cada plan aplica progresión de volumen, variación de intensidad y días de
// recuperación entre sesiones de alta carga.

class RunningPlansData {
  static const List<RunningPlan> plans = [
    // ==================== PLAN 5K - 3 DÍAS/SEMANA ====================
    // Estructura: MÁS CARGA por sesión (4-5 días descanso entre ciclos)
    // Día 1: MODERADO | Día 2: FÁCIL | Día 3: DESAFIANTE
    RunningPlan(
      id: '5k_3dias',
      nombre: '5K en 8 Semanas (3 días)',
      distanciaKm: 5,
      diasPorSemana: 3,
      semanas: [
        Week(weekNumber: 1, sessions: [
          Session(dia: 1, intensidad: 'Moderada', duracion: 25, instrucciones: 'Anda 5 min. Corre 1 min - anda 2 min (×6). Anda 2 min. TOTAL: 25 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 22, instrucciones: 'Anda 5 min. Corre 1 min - anda 1.5 min (×6). Anda 2 min. TOTAL: 22 min'),
          Session(dia: 3, intensidad: 'Desafiante', duracion: 28, instrucciones: 'Anda 5 min. Corre 1.5 min - anda 1.5 min (×7). Anda 2 min. TOTAL: 28 min'),
        ]),
        Week(weekNumber: 2, sessions: [
          Session(dia: 1, intensidad: 'Moderada', duracion: 28, instrucciones: 'Anda 5 min. Corre 1.5 min - anda 2 min (×6). Anda 2 min. TOTAL: 28 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 25, instrucciones: 'Anda 5 min. Corre 1.5 min - anda 1.5 min (×6). Anda 2 min. TOTAL: 25 min'),
          Session(dia: 3, intensidad: 'Desafiante', duracion: 28, instrucciones: 'Anda 5 min. Corre 2 min - anda 1.5 min (×6). Anda 2 min. TOTAL: 28 min'),
        ]),
        Week(weekNumber: 3, sessions: [
          Session(dia: 1, intensidad: 'Moderada', duracion: 28, instrucciones: 'Anda 5 min. Corre 2 min - anda 1.5 min (×6). Anda 2 min. TOTAL: 28 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 28, instrucciones: 'Anda 5 min. Corre 1.5 min - anda 2 min (×6). Anda 2 min. TOTAL: 28 min'),
          Session(dia: 3, intensidad: 'Desafiante', duracion: 28, instrucciones: 'Anda 5 min. Corre 2.5 min - anda 1 min (×6). Anda 2 min. TOTAL: 28 min'),
        ]),
        Week(weekNumber: 4, sessions: [
          Session(dia: 1, intensidad: 'Moderada', duracion: 27, instrucciones: 'Anda 5 min. Corre 2.5 min - anda 1.5 min (×5). Anda 2 min. TOTAL: 27 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 24, instrucciones: 'Anda 5 min. Corre 2 min - anda 1.5 min (×5). Anda 2 min. TOTAL: 24 min'),
          Session(dia: 3, intensidad: 'Desafiante', duracion: 27, instrucciones: 'Anda 5 min. Corre 3 min - anda 1 min (×5). Anda 2 min. TOTAL: 27 min'),
        ]),
        Week(weekNumber: 5, sessions: [
          Session(dia: 1, intensidad: 'Moderada', duracion: 30, instrucciones: 'Anda 5 min. Corre 3 min - anda 1.5 min (×5). Anda 2 min. TOTAL: 30 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 27, instrucciones: 'Anda 5 min. Corre 2.5 min - anda 1.5 min (×5). Anda 2 min. TOTAL: 27 min'),
          Session(dia: 3, intensidad: 'Desafiante', duracion: 25, instrucciones: 'Anda 5 min. Corre 3.5 min - anda 1 min (×4). Anda 2 min. TOTAL: 25 min'),
        ]),
        Week(weekNumber: 6, sessions: [
          Session(dia: 1, intensidad: 'Moderada', duracion: 27, instrucciones: 'Anda 5 min. Corre 3.5 min - anda 1.5 min (×4). Anda 2 min. TOTAL: 27 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 25, instrucciones: 'Anda 5 min. Corre 3 min - anda 1.5 min (×4). Anda 2 min. TOTAL: 25 min'),
          Session(dia: 3, intensidad: 'Desafiante', duracion: 27, instrucciones: 'Anda 5 min. Corre 4 min - anda 1 min (×4). Anda 2 min. TOTAL: 27 min'),
        ]),
        Week(weekNumber: 7, sessions: [
          Session(dia: 1, intensidad: 'Moderada', duracion: 24, instrucciones: 'Anda 5 min. Corre 4 min - anda 1.5 min (×3). Anda 2 min. TOTAL: 24 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 22, instrucciones: 'Anda 5 min. Corre 3.5 min - anda 1.5 min (×3). Anda 2 min. TOTAL: 22 min'),
          Session(dia: 3, intensidad: 'Desafiante', duracion: 24, instrucciones: 'Anda 5 min. Corre 4.5 min - anda 1 min (×3). Anda 2 min. TOTAL: 24 min'),
        ]),
        Week(weekNumber: 8, sessions: [
          Session(dia: 1, intensidad: 'Moderada', duracion: 19, instrucciones: 'Anda 5 min. Corre 5 min - anda 1 min (×2). Anda 2 min. TOTAL: 19 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 18, instrucciones: 'Anda 5 min. Corre 4 min - anda 1.5 min (×2). Anda 2 min. TOTAL: 18 min'),
          Session(dia: 3, intensidad: 'Desafiante', duracion: 40, instrucciones: 'Anda 5 min de calentamiento. Corre 30 min sin parar, con el objetivo de completar 5K. Anda 5 min de enfriamiento. TOTAL: 40 min'),
        ]),
      ],
    ),

    // ==================== PLAN 5K - 4 DÍAS/SEMANA ====================
    // Estructura: CARGA EQUILIBRADA (3 días descanso)
    // Día 1: FÁCIL | Día 2: MODERADO | Día 3: FÁCIL | Día 4: DESAFIANTE
    RunningPlan(
      id: '5k_4dias',
      nombre: '5K en 8 Semanas (4 días)',
      distanciaKm: 5,
      diasPorSemana: 4,
      semanas: [
        Week(weekNumber: 1, sessions: [
          Session(dia: 1, intensidad: 'Fácil', duracion: 22, instrucciones: 'Anda 5 min. Corre 1 min - anda 1.5 min (×6). Anda 2 min. TOTAL: 22 min'),
          Session(dia: 2, intensidad: 'Moderada', duracion: 25, instrucciones: 'Anda 5 min. Corre 1.5 min - anda 1.5 min (×6). Anda 2 min. TOTAL: 25 min'),
          Session(dia: 3, intensidad: 'Fácil', duracion: 22, instrucciones: 'Anda 5 min. Corre 1 min - anda 1.5 min (×6). Anda 2 min. TOTAL: 22 min'),
          Session(dia: 4, intensidad: 'Desafiante', duracion: 24, instrucciones: 'Anda 5 min. Corre 1.5 min - anda 1 min (×7). Anda 2 min. TOTAL: 24 min'),
        ]),
        Week(weekNumber: 2, sessions: [
          Session(dia: 1, intensidad: 'Fácil', duracion: 25, instrucciones: 'Anda 5 min. Corre 1.5 min - anda 1.5 min (×6). Anda 2 min. TOTAL: 25 min'),
          Session(dia: 2, intensidad: 'Moderada', duracion: 24, instrucciones: 'Anda 5 min. Corre 2 min - anda 1.5 min (×5). Anda 2 min. TOTAL: 24 min'),
          Session(dia: 3, intensidad: 'Fácil', duracion: 25, instrucciones: 'Anda 5 min. Corre 1.5 min - anda 1.5 min (×6). Anda 2 min. TOTAL: 25 min'),
          Session(dia: 4, intensidad: 'Desafiante', duracion: 25, instrucciones: 'Anda 5 min. Corre 2 min - anda 1 min (×6). Anda 2 min. TOTAL: 25 min'),
        ]),
        Week(weekNumber: 3, sessions: [
          Session(dia: 1, intensidad: 'Fácil', duracion: 24, instrucciones: 'Anda 5 min. Corre 2 min - anda 1.5 min (×5). Anda 2 min. TOTAL: 24 min'),
          Session(dia: 2, intensidad: 'Moderada', duracion: 27, instrucciones: 'Anda 5 min. Corre 2.5 min - anda 1.5 min (×5). Anda 2 min. TOTAL: 27 min'),
          Session(dia: 3, intensidad: 'Fácil', duracion: 24, instrucciones: 'Anda 5 min. Corre 2 min - anda 1.5 min (×5). Anda 2 min. TOTAL: 24 min'),
          Session(dia: 4, intensidad: 'Desafiante', duracion: 28, instrucciones: 'Anda 5 min. Corre 2.5 min - anda 1 min (×6). Anda 2 min. TOTAL: 28 min'),
        ]),
        Week(weekNumber: 4, sessions: [
          Session(dia: 1, intensidad: 'Fácil', duracion: 27, instrucciones: 'Anda 5 min. Corre 2.5 min - anda 1.5 min (×5). Anda 2 min. TOTAL: 27 min'),
          Session(dia: 2, intensidad: 'Moderada', duracion: 25, instrucciones: 'Anda 5 min. Corre 3 min - anda 1.5 min (×4). Anda 2 min. TOTAL: 25 min'),
          Session(dia: 3, intensidad: 'Fácil', duracion: 27, instrucciones: 'Anda 5 min. Corre 2.5 min - anda 1.5 min (×5). Anda 2 min. TOTAL: 27 min'),
          Session(dia: 4, intensidad: 'Desafiante', duracion: 27, instrucciones: 'Anda 5 min. Corre 3 min - anda 1 min (×5). Anda 2 min. TOTAL: 27 min'),
        ]),
        Week(weekNumber: 5, sessions: [
          Session(dia: 1, intensidad: 'Fácil', duracion: 30, instrucciones: 'Anda 5 min. Corre 3 min - anda 1.5 min (×5). Anda 2 min. TOTAL: 30 min'),
          Session(dia: 2, intensidad: 'Moderada', duracion: 27, instrucciones: 'Anda 5 min. Corre 3.5 min - anda 1.5 min (×4). Anda 2 min. TOTAL: 27 min'),
          Session(dia: 3, intensidad: 'Fácil', duracion: 30, instrucciones: 'Anda 5 min. Corre 3 min - anda 1.5 min (×5). Anda 2 min. TOTAL: 30 min'),
          Session(dia: 4, intensidad: 'Desafiante', duracion: 30, instrucciones: 'Anda 5 min. Corre 3.5 min - anda 1 min (×5). Anda 2 min. TOTAL: 30 min'),
        ]),
        Week(weekNumber: 6, sessions: [
          Session(dia: 1, intensidad: 'Fácil', duracion: 27, instrucciones: 'Anda 5 min. Corre 3.5 min - anda 1.5 min (×4). Anda 2 min. TOTAL: 27 min'),
          Session(dia: 2, intensidad: 'Moderada', duracion: 24, instrucciones: 'Anda 5 min. Corre 4 min - anda 1.5 min (×3). Anda 2 min. TOTAL: 24 min'),
          Session(dia: 3, intensidad: 'Fácil', duracion: 27, instrucciones: 'Anda 5 min. Corre 3.5 min - anda 1.5 min (×4). Anda 2 min. TOTAL: 27 min'),
          Session(dia: 4, intensidad: 'Desafiante', duracion: 27, instrucciones: 'Anda 5 min. Corre 4 min - anda 1 min (×4). Anda 2 min. TOTAL: 27 min'),
        ]),
        Week(weekNumber: 7, sessions: [
          Session(dia: 1, intensidad: 'Fácil', duracion: 24, instrucciones: 'Anda 5 min. Corre 4 min - anda 1.5 min (×3). Anda 2 min. TOTAL: 24 min'),
          Session(dia: 2, intensidad: 'Moderada', duracion: 19, instrucciones: 'Anda 5 min. Corre 4.5 min - anda 1.5 min (×2). Anda 2 min. TOTAL: 19 min'),
          Session(dia: 3, intensidad: 'Fácil', duracion: 24, instrucciones: 'Anda 5 min. Corre 4 min - anda 1.5 min (×3). Anda 2 min. TOTAL: 24 min'),
          Session(dia: 4, intensidad: 'Desafiante', duracion: 24, instrucciones: 'Anda 5 min. Corre 4.5 min - anda 1 min (×3). Anda 2 min. TOTAL: 24 min'),
        ]),
        Week(weekNumber: 8, sessions: [
          Session(dia: 1, intensidad: 'Fácil', duracion: 12, instrucciones: 'Anda 5 min. Corre 5 min sin parar. Anda 2 min. TOTAL: 12 min'),
          Session(dia: 2, intensidad: 'Moderada', duracion: 13, instrucciones: 'Anda 5 min. Corre 5 min sin parar. Anda 3 min. TOTAL: 13 min'),
          Session(dia: 3, intensidad: 'Fácil', duracion: 12, instrucciones: 'Anda 5 min. Corre 5 min sin parar. Anda 2 min. TOTAL: 12 min'),
          Session(dia: 4, intensidad: 'Desafiante', duracion: 40, instrucciones: 'Anda 5 min de calentamiento. Corre 30 min sin parar, con el objetivo de completar 5K. Anda 5 min de enfriamiento. TOTAL: 40 min'),
        ]),
      ],
    ),

    // ==================== PLAN 5K - 5 DÍAS/SEMANA ====================
    // Estructura: MENOS CARGA por sesión (2 días descanso)
    // Día 1: MUY FÁCIL | Día 2: FÁCIL | Día 3: MODERADO | Día 4: FÁCIL | Día 5: MODERADO
    RunningPlan(
      id: '5k_5dias',
      nombre: '5K en 8 Semanas (5 días)',
      distanciaKm: 5,
      diasPorSemana: 5,
      semanas: [
        Week(weekNumber: 1, sessions: [
          Session(dia: 1, intensidad: 'MuyFácil', duracion: 22, instrucciones: 'Anda 5 min. Corre 1 min - anda 2 min (×5). Anda 2 min. TOTAL: 22 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 22, instrucciones: 'Anda 5 min. Corre 1 min - anda 1.5 min (×6). Anda 2 min. TOTAL: 22 min'),
          Session(dia: 3, intensidad: 'Moderada', duracion: 25, instrucciones: 'Anda 5 min. Corre 1.5 min - anda 1.5 min (×6). Anda 2 min. TOTAL: 25 min'),
          Session(dia: 4, intensidad: 'Fácil', duracion: 22, instrucciones: 'Anda 5 min. Corre 1 min - anda 1.5 min (×6). Anda 2 min. TOTAL: 22 min'),
          Session(dia: 5, intensidad: 'Moderada', duracion: 22, instrucciones: 'Anda 5 min. Corre 1.5 min - anda 1 min (×6). Anda 2 min. TOTAL: 22 min'),
        ]),
        Week(weekNumber: 2, sessions: [
          Session(dia: 1, intensidad: 'MuyFácil', duracion: 22, instrucciones: 'Anda 5 min. Corre 1 min - anda 2 min (×5). Anda 2 min. TOTAL: 22 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 25, instrucciones: 'Anda 5 min. Corre 1.5 min - anda 1.5 min (×6). Anda 2 min. TOTAL: 25 min'),
          Session(dia: 3, intensidad: 'Moderada', duracion: 24, instrucciones: 'Anda 5 min. Corre 2 min - anda 1.5 min (×5). Anda 2 min. TOTAL: 24 min'),
          Session(dia: 4, intensidad: 'Fácil', duracion: 25, instrucciones: 'Anda 5 min. Corre 1.5 min - anda 1.5 min (×6). Anda 2 min. TOTAL: 25 min'),
          Session(dia: 5, intensidad: 'Moderada', duracion: 25, instrucciones: 'Anda 5 min. Corre 2 min - anda 1 min (×6). Anda 2 min. TOTAL: 25 min'),
        ]),
        Week(weekNumber: 3, sessions: [
          Session(dia: 1, intensidad: 'MuyFácil', duracion: 24, instrucciones: 'Anda 5 min. Corre 1.5 min - anda 2 min (×5). Anda 2 min. TOTAL: 24 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 24, instrucciones: 'Anda 5 min. Corre 2 min - anda 1.5 min (×5). Anda 2 min. TOTAL: 24 min'),
          Session(dia: 3, intensidad: 'Moderada', duracion: 27, instrucciones: 'Anda 5 min. Corre 2.5 min - anda 1.5 min (×5). Anda 2 min. TOTAL: 27 min'),
          Session(dia: 4, intensidad: 'Fácil', duracion: 24, instrucciones: 'Anda 5 min. Corre 2 min - anda 1.5 min (×5). Anda 2 min. TOTAL: 24 min'),
          Session(dia: 5, intensidad: 'Moderada', duracion: 24, instrucciones: 'Anda 5 min. Corre 2.5 min - anda 1 min (×5). Anda 2 min. TOTAL: 24 min'),
        ]),
        Week(weekNumber: 4, sessions: [
          Session(dia: 1, intensidad: 'MuyFácil', duracion: 23, instrucciones: 'Anda 5 min. Corre 2 min - anda 2 min (×4). Anda 2 min. TOTAL: 23 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 27, instrucciones: 'Anda 5 min. Corre 2.5 min - anda 1.5 min (×5). Anda 2 min. TOTAL: 27 min'),
          Session(dia: 3, intensidad: 'Moderada', duracion: 25, instrucciones: 'Anda 5 min. Corre 3 min - anda 1.5 min (×4). Anda 2 min. TOTAL: 25 min'),
          Session(dia: 4, intensidad: 'Fácil', duracion: 27, instrucciones: 'Anda 5 min. Corre 2.5 min - anda 1.5 min (×5). Anda 2 min. TOTAL: 27 min'),
          Session(dia: 5, intensidad: 'Moderada', duracion: 23, instrucciones: 'Anda 5 min. Corre 3 min - anda 1 min (×4). Anda 2 min. TOTAL: 23 min'),
        ]),
        Week(weekNumber: 5, sessions: [
          Session(dia: 1, intensidad: 'MuyFácil', duracion: 25, instrucciones: 'Anda 5 min. Corre 2.5 min - anda 2 min (×4). Anda 2 min. TOTAL: 25 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 25, instrucciones: 'Anda 5 min. Corre 3 min - anda 1.5 min (×4). Anda 2 min. TOTAL: 25 min'),
          Session(dia: 3, intensidad: 'Moderada', duracion: 27, instrucciones: 'Anda 5 min. Corre 3.5 min - anda 1.5 min (×4). Anda 2 min. TOTAL: 27 min'),
          Session(dia: 4, intensidad: 'Fácil', duracion: 25, instrucciones: 'Anda 5 min. Corre 3 min - anda 1.5 min (×4). Anda 2 min. TOTAL: 25 min'),
          Session(dia: 5, intensidad: 'Moderada', duracion: 25, instrucciones: 'Anda 5 min. Corre 3.5 min - anda 1 min (×4). Anda 2 min. TOTAL: 25 min'),
        ]),
        Week(weekNumber: 6, sessions: [
          Session(dia: 1, intensidad: 'MuyFácil', duracion: 22, instrucciones: 'Anda 5 min. Corre 3 min - anda 2 min (×3). Anda 2 min. TOTAL: 22 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 22, instrucciones: 'Anda 5 min. Corre 3.5 min - anda 1.5 min (×3). Anda 2 min. TOTAL: 22 min'),
          Session(dia: 3, intensidad: 'Moderada', duracion: 24, instrucciones: 'Anda 5 min. Corre 4 min - anda 1.5 min (×3). Anda 2 min. TOTAL: 24 min'),
          Session(dia: 4, intensidad: 'Fácil', duracion: 22, instrucciones: 'Anda 5 min. Corre 3.5 min - anda 1.5 min (×3). Anda 2 min. TOTAL: 22 min'),
          Session(dia: 5, intensidad: 'Moderada', duracion: 22, instrucciones: 'Anda 5 min. Corre 4 min - anda 1 min (×3). Anda 2 min. TOTAL: 22 min'),
        ]),
        Week(weekNumber: 7, sessions: [
          Session(dia: 1, intensidad: 'MuyFácil', duracion: 18, instrucciones: 'Anda 5 min. Corre 3.5 min - anda 2 min (×2). Anda 2 min. TOTAL: 18 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 18, instrucciones: 'Anda 5 min. Corre 4 min - anda 1.5 min (×2). Anda 2 min. TOTAL: 18 min'),
          Session(dia: 3, intensidad: 'Moderada', duracion: 19, instrucciones: 'Anda 5 min. Corre 4.5 min - anda 1.5 min (×2). Anda 2 min. TOTAL: 19 min'),
          Session(dia: 4, intensidad: 'Fácil', duracion: 18, instrucciones: 'Anda 5 min. Corre 4 min - anda 1.5 min (×2). Anda 2 min. TOTAL: 18 min'),
          Session(dia: 5, intensidad: 'Moderada', duracion: 18, instrucciones: 'Anda 5 min. Corre 4.5 min - anda 1 min (×2). Anda 2 min. TOTAL: 18 min'),
        ]),
        Week(weekNumber: 8, sessions: [
          Session(dia: 1, intensidad: 'MuyFácil', duracion: 10, instrucciones: 'Anda 5 min. Corre 3 min sin parar. Anda 2 min. TOTAL: 10 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 11, instrucciones: 'Anda 5 min. Corre 4 min sin parar. Anda 2 min. TOTAL: 11 min'),
          Session(dia: 3, intensidad: 'Moderada', duracion: 12, instrucciones: 'Anda 5 min. Corre 5 min sin parar. Anda 2 min. TOTAL: 12 min'),
          Session(dia: 4, intensidad: 'Fácil', duracion: 11, instrucciones: 'Anda 5 min. Corre 4 min sin parar. Anda 2 min. TOTAL: 11 min'),
          Session(dia: 5, intensidad: 'Desafiante', duracion: 40, instrucciones: 'Anda 5 min de calentamiento. Corre 30 min sin parar, con el objetivo de completar 5K. Anda 5 min de enfriamiento. TOTAL: 40 min'),
        ]),
      ],
    ),

    // ==================== PLAN 10K - 3 DÍAS/SEMANA ====================
    RunningPlan(
      id: '10k_3dias',
      nombre: '10K en 8 Semanas (3 días)',
      distanciaKm: 10,
      diasPorSemana: 3,
      semanas: [
        Week(weekNumber: 1, sessions: [
          Session(dia: 1, intensidad: 'Moderada', duracion: 28, instrucciones: 'Anda 5 min. Corre 1.5 min - anda 2 min (×6). Anda 2 min. TOTAL: 28 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 25, instrucciones: 'Anda 5 min. Corre 1.5 min - anda 1.5 min (×6). Anda 2 min. TOTAL: 25 min'),
          Session(dia: 3, intensidad: 'Desafiante', duracion: 32, instrucciones: 'Anda 5 min. Corre 2 min - anda 1.5 min (×7). Anda 2 min. TOTAL: 32 min'),
        ]),
        Week(weekNumber: 2, sessions: [
          Session(dia: 1, intensidad: 'Moderada', duracion: 27, instrucciones: 'Anda 5 min. Corre 2 min - anda 2 min (×5). Anda 2 min. TOTAL: 27 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 24, instrucciones: 'Anda 5 min. Corre 2 min - anda 1.5 min (×5). Anda 2 min. TOTAL: 24 min'),
          Session(dia: 3, intensidad: 'Desafiante', duracion: 32, instrucciones: 'Anda 5 min. Corre 2.5 min - anda 1 min (×7). Anda 2 min. TOTAL: 32 min'),
        ]),
        Week(weekNumber: 3, sessions: [
          Session(dia: 1, intensidad: 'Moderada', duracion: 30, instrucciones: 'Anda 5 min. Corre 2.5 min - anda 2 min (×5). Anda 2 min. TOTAL: 30 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 27, instrucciones: 'Anda 5 min. Corre 2.5 min - anda 1.5 min (×5). Anda 2 min. TOTAL: 27 min'),
          Session(dia: 3, intensidad: 'Desafiante', duracion: 31, instrucciones: 'Anda 5 min. Corre 3 min - anda 1 min (×6). Anda 2 min. TOTAL: 31 min'),
        ]),
        Week(weekNumber: 4, sessions: [
          Session(dia: 1, intensidad: 'Moderada', duracion: 27, instrucciones: 'Anda 5 min. Corre 3 min - anda 2 min (×4). Anda 2 min. TOTAL: 27 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 25, instrucciones: 'Anda 5 min. Corre 3 min - anda 1.5 min (×4). Anda 2 min. TOTAL: 25 min'),
          Session(dia: 3, intensidad: 'Desafiante', duracion: 34, instrucciones: 'Anda 5 min. Corre 3.5 min - anda 1 min (×6). Anda 2 min. TOTAL: 34 min'),
        ]),
        Week(weekNumber: 5, sessions: [
          Session(dia: 1, intensidad: 'Moderada', duracion: 29, instrucciones: 'Anda 5 min. Corre 3.5 min - anda 2 min (×4). Anda 2 min. TOTAL: 29 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 27, instrucciones: 'Anda 5 min. Corre 3.5 min - anda 1.5 min (×4). Anda 2 min. TOTAL: 27 min'),
          Session(dia: 3, intensidad: 'Desafiante', duracion: 31, instrucciones: 'Anda 5 min. Corre 5 min - anda 1 min (×4). Anda 2 min. TOTAL: 31 min'),
        ]),
        Week(weekNumber: 6, sessions: [
          Session(dia: 1, intensidad: 'Moderada', duracion: 25, instrucciones: 'Anda 5 min. Corre 4.5 min - anda 1.5 min (×3). Anda 2 min. TOTAL: 25 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 18, instrucciones: 'Anda 5 min. Corre 4.5 min - anda 1 min (×2). Anda 2 min. TOTAL: 18 min'),
          Session(dia: 3, intensidad: 'Desafiante', duracion: 25, instrucciones: 'Anda 5 min. Corre 6 min - anda 1 min (×2). Corre 4 min. Anda 2 min. TOTAL: 25 min'),
        ]),
        Week(weekNumber: 7, sessions: [
          Session(dia: 1, intensidad: 'Moderada', duracion: 27, instrucciones: 'Anda 5 min. Corre 6 min - anda 1.5 min (×2). Corre 5 min. Anda 2 min. TOTAL: 27 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 14, instrucciones: 'Anda 5 min. Corre 7 min sin parar. Anda 2 min. TOTAL: 14 min'),
          Session(dia: 3, intensidad: 'Desafiante', duracion: 18, instrucciones: 'Anda 5 min. Corre 8 min - anda 1 min. Corre 2 min. Anda 2 min. TOTAL: 18 min'),
        ]),
        Week(weekNumber: 8, sessions: [
          Session(dia: 1, intensidad: 'Moderada', duracion: 17, instrucciones: 'Anda 5 min. Corre 10 min sin parar. Anda 2 min. TOTAL: 17 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 18, instrucciones: 'Anda 5 min. Corre 10 min sin parar. Anda 3 min. TOTAL: 18 min'),
          Session(dia: 3, intensidad: 'Desafiante', duracion: 70, instrucciones: 'Anda 5 min de calentamiento. Corre 60 min sin parar, con el objetivo de completar 10K. Anda 5 min de enfriamiento. TOTAL: 70 min'),
        ]),
      ],
    ),

    // ==================== PLAN 10K - 4 DÍAS/SEMANA ====================
    RunningPlan(
      id: '10k_4dias',
      nombre: '10K en 8 Semanas (4 días)',
      distanciaKm: 10,
      diasPorSemana: 4,
      semanas: [
        Week(weekNumber: 1, sessions: [
          Session(dia: 1, intensidad: 'Fácil', duracion: 25, instrucciones: 'Anda 5 min. Corre 1.5 min - anda 1.5 min (×6). Anda 2 min. TOTAL: 25 min'),
          Session(dia: 2, intensidad: 'Moderada', duracion: 28, instrucciones: 'Anda 5 min. Corre 2 min - anda 1.5 min (×6). Anda 2 min. TOTAL: 28 min'),
          Session(dia: 3, intensidad: 'Fácil', duracion: 25, instrucciones: 'Anda 5 min. Corre 1.5 min - anda 1.5 min (×6). Anda 2 min. TOTAL: 25 min'),
          Session(dia: 4, intensidad: 'Desafiante', duracion: 28, instrucciones: 'Anda 5 min. Corre 2.5 min - anda 1 min (×6). Anda 2 min. TOTAL: 28 min'),
        ]),
        Week(weekNumber: 2, sessions: [
          Session(dia: 1, intensidad: 'Fácil', duracion: 28, instrucciones: 'Anda 5 min. Corre 2 min - anda 1.5 min (×6). Anda 2 min. TOTAL: 28 min'),
          Session(dia: 2, intensidad: 'Moderada', duracion: 27, instrucciones: 'Anda 5 min. Corre 2.5 min - anda 1.5 min (×5). Anda 2 min. TOTAL: 27 min'),
          Session(dia: 3, intensidad: 'Fácil', duracion: 28, instrucciones: 'Anda 5 min. Corre 2 min - anda 1.5 min (×6). Anda 2 min. TOTAL: 28 min'),
          Session(dia: 4, intensidad: 'Desafiante', duracion: 31, instrucciones: 'Anda 5 min. Corre 3 min - anda 1 min (×6). Anda 2 min. TOTAL: 31 min'),
        ]),
        Week(weekNumber: 3, sessions: [
          Session(dia: 1, intensidad: 'Fácil', duracion: 27, instrucciones: 'Anda 5 min. Corre 2.5 min - anda 1.5 min (×5). Anda 2 min. TOTAL: 27 min'),
          Session(dia: 2, intensidad: 'Moderada', duracion: 30, instrucciones: 'Anda 5 min. Corre 3 min - anda 1.5 min (×5). Anda 2 min. TOTAL: 30 min'),
          Session(dia: 3, intensidad: 'Fácil', duracion: 27, instrucciones: 'Anda 5 min. Corre 2.5 min - anda 1.5 min (×5). Anda 2 min. TOTAL: 27 min'),
          Session(dia: 4, intensidad: 'Desafiante', duracion: 30, instrucciones: 'Anda 5 min. Corre 3.5 min - anda 1 min (×5). Anda 2 min. TOTAL: 30 min'),
        ]),
        Week(weekNumber: 4, sessions: [
          Session(dia: 1, intensidad: 'Fácil', duracion: 30, instrucciones: 'Anda 5 min. Corre 3 min - anda 1.5 min (×5). Anda 2 min. TOTAL: 30 min'),
          Session(dia: 2, intensidad: 'Moderada', duracion: 27, instrucciones: 'Anda 5 min. Corre 3.5 min - anda 1.5 min (×4). Anda 2 min. TOTAL: 27 min'),
          Session(dia: 3, intensidad: 'Fácil', duracion: 30, instrucciones: 'Anda 5 min. Corre 3 min - anda 1.5 min (×5). Anda 2 min. TOTAL: 30 min'),
          Session(dia: 4, intensidad: 'Desafiante', duracion: 32, instrucciones: 'Anda 5 min. Corre 4 min - anda 1 min (×5). Anda 2 min. TOTAL: 32 min'),
        ]),
        Week(weekNumber: 5, sessions: [
          Session(dia: 1, intensidad: 'Fácil', duracion: 27, instrucciones: 'Anda 5 min. Corre 3.5 min - anda 1.5 min (×4). Anda 2 min. TOTAL: 27 min'),
          Session(dia: 2, intensidad: 'Moderada', duracion: 29, instrucciones: 'Anda 5 min. Corre 4 min - anda 1.5 min (×4). Anda 2 min. TOTAL: 29 min'),
          Session(dia: 3, intensidad: 'Fácil', duracion: 27, instrucciones: 'Anda 5 min. Corre 3.5 min - anda 1.5 min (×4). Anda 2 min. TOTAL: 27 min'),
          Session(dia: 4, intensidad: 'Desafiante', duracion: 31, instrucciones: 'Anda 5 min. Corre 5 min - anda 1 min (×4). Anda 2 min. TOTAL: 31 min'),
        ]),
        Week(weekNumber: 6, sessions: [
          Session(dia: 1, intensidad: 'Fácil', duracion: 29, instrucciones: 'Anda 5 min. Corre 4 min - anda 1.5 min (×4). Anda 2 min. TOTAL: 29 min'),
          Session(dia: 2, intensidad: 'Moderada', duracion: 26, instrucciones: 'Anda 5 min. Corre 5 min - anda 1.5 min (×3). Anda 2 min. TOTAL: 26 min'),
          Session(dia: 3, intensidad: 'Fácil', duracion: 29, instrucciones: 'Anda 5 min. Corre 4 min - anda 1.5 min (×4). Anda 2 min. TOTAL: 29 min'),
          Session(dia: 4, intensidad: 'Desafiante', duracion: 24, instrucciones: 'Anda 5 min. Corre 6 min - anda 1 min (×2). Corre 3 min. Anda 2 min. TOTAL: 24 min'),
        ]),
        Week(weekNumber: 7, sessions: [
          Session(dia: 1, intensidad: 'Fácil', duracion: 23, instrucciones: 'Anda 5 min. Corre 5 min - anda 1.5 min (×2). Corre 3 min. Anda 2 min. TOTAL: 23 min'),
          Session(dia: 2, intensidad: 'Moderada', duracion: 24, instrucciones: 'Anda 5 min. Corre 6 min - anda 1.5 min (×2). Corre 2 min. Anda 2 min. TOTAL: 24 min'),
          Session(dia: 3, intensidad: 'Fácil', duracion: 23, instrucciones: 'Anda 5 min. Corre 5 min - anda 1.5 min (×2). Corre 3 min. Anda 2 min. TOTAL: 23 min'),
          Session(dia: 4, intensidad: 'Desafiante', duracion: 19, instrucciones: 'Anda 5 min. Corre 8 min - anda 1 min. Corre 3 min. Anda 2 min. TOTAL: 19 min'),
        ]),
        Week(weekNumber: 8, sessions: [
          Session(dia: 1, intensidad: 'Fácil', duracion: 14, instrucciones: 'Anda 5 min. Corre 7 min sin parar. Anda 2 min. TOTAL: 14 min'),
          Session(dia: 2, intensidad: 'Moderada', duracion: 15, instrucciones: 'Anda 5 min. Corre 8 min sin parar. Anda 2 min. TOTAL: 15 min'),
          Session(dia: 3, intensidad: 'Fácil', duracion: 14, instrucciones: 'Anda 5 min. Corre 7 min sin parar. Anda 2 min. TOTAL: 14 min'),
          Session(dia: 4, intensidad: 'Desafiante', duracion: 70, instrucciones: 'Anda 5 min de calentamiento. Corre 60 min sin parar, con el objetivo de completar 10K. Anda 5 min de enfriamiento. TOTAL: 70 min'),
        ]),
      ],
    ),

    // ==================== PLAN 10K - 5 DÍAS/SEMANA ====================
    RunningPlan(
      id: '10k_5dias',
      nombre: '10K en 8 Semanas (5 días)',
      distanciaKm: 10,
      diasPorSemana: 5,
      semanas: [
        Week(weekNumber: 1, sessions: [
          Session(dia: 1, intensidad: 'MuyFácil', duracion: 21, instrucciones: 'Anda 5 min. Corre 1.5 min - anda 2 min (×4). Anda 2 min. TOTAL: 21 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 25, instrucciones: 'Anda 5 min. Corre 1.5 min - anda 1.5 min (×6). Anda 2 min. TOTAL: 25 min'),
          Session(dia: 3, intensidad: 'Moderada', duracion: 28, instrucciones: 'Anda 5 min. Corre 2 min - anda 1.5 min (×6). Anda 2 min. TOTAL: 28 min'),
          Session(dia: 4, intensidad: 'Fácil', duracion: 25, instrucciones: 'Anda 5 min. Corre 1.5 min - anda 1.5 min (×6). Anda 2 min. TOTAL: 25 min'),
          Session(dia: 5, intensidad: 'Moderada', duracion: 25, instrucciones: 'Anda 5 min. Corre 2 min - anda 1 min (×6). Anda 2 min. TOTAL: 25 min'),
        ]),
        Week(weekNumber: 2, sessions: [
          Session(dia: 1, intensidad: 'MuyFácil', duracion: 23, instrucciones: 'Anda 5 min. Corre 2 min - anda 2 min (×4). Anda 2 min. TOTAL: 23 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 24, instrucciones: 'Anda 5 min. Corre 2 min - anda 1.5 min (×5). Anda 2 min. TOTAL: 24 min'),
          Session(dia: 3, intensidad: 'Moderada', duracion: 27, instrucciones: 'Anda 5 min. Corre 2.5 min - anda 1.5 min (×5). Anda 2 min. TOTAL: 27 min'),
          Session(dia: 4, intensidad: 'Fácil', duracion: 24, instrucciones: 'Anda 5 min. Corre 2 min - anda 1.5 min (×5). Anda 2 min. TOTAL: 24 min'),
          Session(dia: 5, intensidad: 'Moderada', duracion: 24, instrucciones: 'Anda 5 min. Corre 2.5 min - anda 1 min (×5). Anda 2 min. TOTAL: 24 min'),
        ]),
        Week(weekNumber: 3, sessions: [
          Session(dia: 1, intensidad: 'MuyFácil', duracion: 20, instrucciones: 'Anda 5 min. Corre 2.5 min - anda 2 min (×3). Anda 2 min. TOTAL: 20 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 27, instrucciones: 'Anda 5 min. Corre 2.5 min - anda 1.5 min (×5). Anda 2 min. TOTAL: 27 min'),
          Session(dia: 3, intensidad: 'Moderada', duracion: 25, instrucciones: 'Anda 5 min. Corre 3 min - anda 1.5 min (×4). Anda 2 min. TOTAL: 25 min'),
          Session(dia: 4, intensidad: 'Fácil', duracion: 27, instrucciones: 'Anda 5 min. Corre 2.5 min - anda 1.5 min (×5). Anda 2 min. TOTAL: 27 min'),
          Session(dia: 5, intensidad: 'Moderada', duracion: 23, instrucciones: 'Anda 5 min. Corre 3 min - anda 1 min (×4). Anda 2 min. TOTAL: 23 min'),
        ]),
        Week(weekNumber: 4, sessions: [
          Session(dia: 1, intensidad: 'MuyFácil', duracion: 22, instrucciones: 'Anda 5 min. Corre 3 min - anda 2 min (×3). Anda 2 min. TOTAL: 22 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 25, instrucciones: 'Anda 5 min. Corre 3 min - anda 1.5 min (×4). Anda 2 min. TOTAL: 25 min'),
          Session(dia: 3, intensidad: 'Moderada', duracion: 27, instrucciones: 'Anda 5 min. Corre 3.5 min - anda 1.5 min (×4). Anda 2 min. TOTAL: 27 min'),
          Session(dia: 4, intensidad: 'Fácil', duracion: 25, instrucciones: 'Anda 5 min. Corre 3 min - anda 1.5 min (×4). Anda 2 min. TOTAL: 25 min'),
          Session(dia: 5, intensidad: 'Moderada', duracion: 25, instrucciones: 'Anda 5 min. Corre 3.5 min - anda 1 min (×4). Anda 2 min. TOTAL: 25 min'),
        ]),
        Week(weekNumber: 5, sessions: [
          Session(dia: 1, intensidad: 'MuyFácil', duracion: 18, instrucciones: 'Anda 5 min. Corre 3.5 min - anda 2 min (×2). Anda 2 min. TOTAL: 18 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 22, instrucciones: 'Anda 5 min. Corre 3.5 min - anda 1.5 min (×3). Anda 2 min. TOTAL: 22 min'),
          Session(dia: 3, intensidad: 'Moderada', duracion: 24, instrucciones: 'Anda 5 min. Corre 4 min - anda 1.5 min (×3). Anda 2 min. TOTAL: 24 min'),
          Session(dia: 4, intensidad: 'Fácil', duracion: 22, instrucciones: 'Anda 5 min. Corre 3.5 min - anda 1.5 min (×3). Anda 2 min. TOTAL: 22 min'),
          Session(dia: 5, intensidad: 'Moderada', duracion: 22, instrucciones: 'Anda 5 min. Corre 4 min - anda 1 min (×3). Anda 2 min. TOTAL: 22 min'),
        ]),
        Week(weekNumber: 6, sessions: [
          Session(dia: 1, intensidad: 'MuyFácil', duracion: 19, instrucciones: 'Anda 5 min. Corre 4 min - anda 2 min (×2). Anda 2 min. TOTAL: 19 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 20, instrucciones: 'Anda 5 min. Corre 4 min - anda 1.5 min (×2). Corre 2 min. Anda 2 min. TOTAL: 20 min'),
          Session(dia: 3, intensidad: 'Moderada', duracion: 22, instrucciones: 'Anda 5 min. Corre 5 min - anda 1.5 min (×2). Corre 2 min. Anda 2 min. TOTAL: 22 min'),
          Session(dia: 4, intensidad: 'Fácil', duracion: 20, instrucciones: 'Anda 5 min. Corre 4 min - anda 1.5 min (×2). Corre 2 min. Anda 2 min. TOTAL: 20 min'),
          Session(dia: 5, intensidad: 'Moderada', duracion: 15, instrucciones: 'Anda 5 min. Corre 5 min - anda 1 min. Corre 2 min. Anda 2 min. TOTAL: 15 min'),
        ]),
        Week(weekNumber: 7, sessions: [
          Session(dia: 1, intensidad: 'MuyFácil', duracion: 16, instrucciones: 'Anda 5 min. Corre 5 min - anda 1.5 min (×1). Corre 3 min. Anda 2 min. TOTAL: 16 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 16, instrucciones: 'Anda 5 min. Corre 6 min - anda 1.5 min (×1). Corre 1 min. Anda 2 min. TOTAL: 16 min'),
          Session(dia: 3, intensidad: 'Moderada', duracion: 17, instrucciones: 'Anda 5 min. Corre 7 min - anda 1 min. Corre 2 min. Anda 2 min. TOTAL: 17 min'),
          Session(dia: 4, intensidad: 'Fácil', duracion: 16, instrucciones: 'Anda 5 min. Corre 6 min - anda 1.5 min (×1). Corre 1 min. Anda 2 min. TOTAL: 16 min'),
          Session(dia: 5, intensidad: 'Moderada', duracion: 16, instrucciones: 'Anda 5 min. Corre 7 min - anda 1 min. Corre 1 min. Anda 2 min. TOTAL: 16 min'),
        ]),
        Week(weekNumber: 8, sessions: [
          Session(dia: 1, intensidad: 'MuyFácil', duracion: 11, instrucciones: 'Anda 5 min. Corre 4 min sin parar. Anda 2 min. TOTAL: 11 min'),
          Session(dia: 2, intensidad: 'Fácil', duracion: 12, instrucciones: 'Anda 5 min. Corre 5 min sin parar. Anda 2 min. TOTAL: 12 min'),
          Session(dia: 3, intensidad: 'Moderada', duracion: 14, instrucciones: 'Anda 5 min. Corre 7 min sin parar. Anda 2 min. TOTAL: 14 min'),
          Session(dia: 4, intensidad: 'Fácil', duracion: 12, instrucciones: 'Anda 5 min. Corre 5 min sin parar. Anda 2 min. TOTAL: 12 min'),
          Session(dia: 5, intensidad: 'Desafiante', duracion: 70, instrucciones: 'Anda 5 min de calentamiento. Corre 60 min sin parar, con el objetivo de completar 10K. Anda 5 min de enfriamiento. TOTAL: 70 min'),
        ]),
      ],
    ),
  ];
}

/// Modelo de Plan de Running
class RunningPlan {
  final String id;
  final String nombre;
  final int distanciaKm;
  final int diasPorSemana;
  final List<Week> semanas;

  const RunningPlan({
    required this.id,
    required this.nombre,
    required this.distanciaKm,
    required this.diasPorSemana,
    required this.semanas,
  });
}

/// Modelo de Semana
class Week {
  final int weekNumber;
  final List<Session> sessions;

  const Week({
    required this.weekNumber,
    required this.sessions,
  });
}

/// Modelo de Sesión (Día 1, 2, 3, 4, 5 - NO ESPECÍFICO)
class Session {
  final int dia; // 1, 2, 3, 4, 5 (el usuario elige qué días)
  final String intensidad; // MuyFácil, Fácil, Moderada, Desafiante
  final int duracion; // en minutos (CALCULADO CORRECTAMENTE)
  final String instrucciones; // Descripción detallada con tiempo total

  const Session({
    required this.dia,
    required this.intensidad,
    required this.duracion,
    required this.instrucciones,
  });
}
