/**
 * Rellena un usuario con 3 semanas de datos creíbles, para poder enseñar
 * el motor de calorías adaptativas y las gráficas en la defensa del TFG.
 *
 *   node poblar_demo.js <uid>            → rellena
 *   node poblar_demo.js <uid> --borrar   → deja el usuario limpio
 *
 * El uid se saca de Firebase Console → Authentication → columna "User UID".
 */

import { initializeApp, cert } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import fs from 'fs';

const CLAVE = './serviceAccountKey.json';
if (!fs.existsSync(CLAVE)) {
  console.error('No encuentro serviceAccountKey.json');
  process.exit(1);
}

const uid = process.argv[2];
const borrar = process.argv.includes('--borrar');

if (!uid) {
  console.error('Uso: node poblar_demo.js <uid> [--borrar]');
  process.exit(1);
}

initializeApp({ credential: cert(JSON.parse(fs.readFileSync(CLAVE, 'utf8'))) });
const db = getFirestore();

const DIAS = 21;
const PESO_INICIAL = 82.0;
const OBJETIVO_KCAL = 2400;

const clave = (d) =>
  `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(
    d.getDate()
  ).padStart(2, '0')}`;

const hace = (dias) => {
  const d = new Date();
  d.setDate(d.getDate() - dias);
  d.setHours(13, 0, 0, 0);
  return d;
};

/** Ruido aleatorio con distribución más natural que Math.random plano */
const ruido = (amplitud) =>
  ((Math.random() + Math.random() + Math.random()) / 3 - 0.5) * 2 * amplitud;

// Comidas tipo, con macros reales de nuestro catálogo
const COMIDAS = {
  desayuno: [
    { foodId: 'avena', nombre: 'Copos de avena', g: 60, kcal: 233, p: 10.2, c: 39.6, gr: 4.2 },
    { foodId: 'leche', nombre: 'Leche semidesnatada', g: 250, kcal: 115, p: 8, c: 12, gr: 4 },
    { foodId: 'platano', nombre: 'Plátanos', g: 120, kcal: 107, p: 1.3, c: 27.6, gr: 0.4 },
  ],
  comida: [
    { foodId: 'pechuga_pollo', nombre: 'Pechuga de pollo', g: 180, kcal: 297, p: 55.8, c: 0, gr: 6.5 },
    { foodId: 'arroz', nombre: 'Arroz blanco', g: 90, kcal: 315, p: 6.3, c: 70.2, gr: 0.5 },
    { foodId: 'brocoli', nombre: 'Brócoli', g: 200, kcal: 68, p: 5.6, c: 14, gr: 0.8 },
    { foodId: 'aceite_oliva', nombre: 'Aceite de oliva virgen', g: 12, kcal: 106, p: 0, c: 0, gr: 12 },
  ],
  cena: [
    { foodId: 'merluza', nombre: 'Merluza', g: 180, kcal: 160, p: 32.4, c: 0, gr: 3.2 },
    { foodId: 'patata', nombre: 'Patatas', g: 250, kcal: 193, p: 5, c: 42.5, gr: 0.3 },
    { foodId: 'tomate', nombre: 'Tomates', g: 150, kcal: 27, p: 1.4, c: 5.9, gr: 0.3 },
  ],
  snack: [
    { foodId: 'yogur_griego', nombre: 'Yogur griego 0%', g: 150, kcal: 89, p: 15, c: 5.4, gr: 0.6 },
    { foodId: 'almendras', nombre: 'Almendras', g: 30, kcal: 174, p: 6.3, c: 6.6, gr: 15 },
  ],
};

// Días de gimnasio: rutina de 4 días repetida
const SESIONES = [
  { dayId: 'day_1', nombre: 'Día 1 · Pecho y tríceps',
    ejercicios: [
      { id: 'gym_pecho_001', nombre: 'Press de Banca Plano', peso: 70, reps: 8, series: 4 },
      { id: 'gym_pecho_004', nombre: 'Press de Pecho con Mancuernas', peso: 26, reps: 10, series: 3 },
      { id: 'gym_pecho_010', nombre: 'Máquina Pectoral', peso: 45, reps: 12, series: 3 },
      { id: 'gym_triceps_001', nombre: 'Extensión de Tríceps en Polea', peso: 30, reps: 12, series: 3 },
    ] },
  { dayId: 'day_2', nombre: 'Día 2 · Espalda y bíceps',
    ejercicios: [
      { id: 'gym_espalda_008', nombre: 'Remo con Barra', peso: 60, reps: 8, series: 4 },
      { id: 'gym_espalda_001', nombre: 'Jalón Lateral', peso: 55, reps: 10, series: 3 },
      { id: 'gym_biceps_001', nombre: 'Curl de Bíceps con Barra', peso: 30, reps: 10, series: 3 },
      { id: 'gym_biceps_008', nombre: 'Curl Martillo', peso: 14, reps: 12, series: 3 },
    ] },
  { dayId: 'day_3', nombre: 'Día 3 · Pierna',
    ejercicios: [
      { id: 'gym_piernas_002', nombre: 'Sentadilla con Barra', peso: 90, reps: 6, series: 4 },
      { id: 'gym_espalda_018', nombre: 'Peso Muerto Rumano', peso: 80, reps: 8, series: 4 },
      { id: 'gym_piernas_004', nombre: 'Prensa de Piernas', peso: 160, reps: 12, series: 3 },
      { id: 'gym_pantorrillas_002', nombre: 'Elevación de Talones en Máquina', peso: 70, reps: 15, series: 3 },
    ] },
  { dayId: 'day_4', nombre: 'Día 4 · Hombro y core',
    ejercicios: [
      { id: 'gym_hombros_001', nombre: 'Press Militar', peso: 40, reps: 8, series: 4 },
      { id: 'gym_hombros_003', nombre: 'Elevaciones Laterales', peso: 10, reps: 15, series: 3 },
      { id: 'gym_espalda_013', nombre: 'Face Pulls', peso: 25, reps: 15, series: 3 },
      { id: 'gym_core_009', nombre: 'Cable Crunch', peso: 35, reps: 15, series: 3 },
    ] },
];

const COLECCIONES = [
  'food_log', 'food_recent', 'water_log', 'weight_log',
  'set_logs', 'exercise_records', 'gym_history', 'recipe_log',
];

async function vaciar() {
  for (const nombre of COLECCIONES) {
    const snap = await db.collection('users').doc(uid).collection(nombre).get();
    if (snap.empty) continue;
    const batch = db.batch();
    snap.docs.forEach((d) => batch.delete(d.ref));
    await batch.commit();
    console.log(`${nombre}: ${snap.size} borrados`);
  }
}

async function poblar() {
  const col = (n) => db.collection('users').doc(uid).collection(n);

  let escritas = 0;
  let peso = PESO_INICIAL;

  for (let i = DIAS; i >= 0; i--) {
    const fecha = hace(i);
    const dia = clave(fecha);
    const batch = db.batch();

    // ---------- COMIDAS ----------
    // Come algo menos de su gasto, con variación natural entre días
    const factor = 1 + ruido(0.12);
    for (const [momento, alimentos] of Object.entries(COMIDAS)) {
      // Un día de cada siete se salta el snack, como pasa en la vida real
      if (momento === 'snack' && i % 7 === 3) continue;

      for (const a of alimentos) {
        const g = Math.round(a.g * factor);
        const hora = new Date(fecha);
        hora.setHours({ desayuno: 8, comida: 14, cena: 21, snack: 18 }[momento]);

        batch.set(col('food_log').doc(), {
          foodId: a.foodId,
          nombre: a.nombre,
          gramos: g,
          kcal: Math.round((a.kcal * g) / a.g),
          proteina: +((a.p * g) / a.g).toFixed(1),
          carbos: +((a.c * g) / a.g).toFixed(1),
          grasa: +((a.gr * g) / a.g).toFixed(1),
          momento,
          fecha: hora.toISOString(),
          dia,
        });
        escritas++;
      }
    }

    // ---------- AGUA ----------
    batch.set(col('water_log').doc(dia), {
      dia,
      vasos: 5 + Math.floor(Math.random() * 4),
    });

    // ---------- PESO ----------
    // Tendencia real a la baja + ruido diario de agua y glucógeno.
    // Es justo lo que el motor adaptativo tiene que saber filtrar.
    peso -= 0.055;
    if (i % 2 === 0) {
      batch.set(col('weight_log').doc(dia), {
        kg: +(peso + ruido(0.7)).toFixed(1),
        fecha: fecha.toISOString(),
        dia,
      });
    }

    // ---------- GIMNASIO ----------
    // Entrena lunes, martes, jueves y viernes
    const diaSemana = fecha.getDay();
    if ([1, 2, 4, 5].includes(diaSemana)) {
      const sesion = SESIONES[[1, 2, 4, 5].indexOf(diaSemana)];
      const semana = Math.floor((DIAS - i) / 7);
      let seriesTotales = 0;

      for (const ej of sesion.ejercicios) {
        // Progresión: sube algo de peso cada semana
        const pesoHoy = ej.peso + semana * (ej.peso > 50 ? 2.5 : 1.25);
        for (let s = 1; s <= ej.series; s++) {
          // Las últimas series bajan alguna repetición, como en la realidad
          const reps = Math.max(4, ej.reps - (s > 2 ? 1 : 0));
          batch.set(col('set_logs').doc(), {
            exerciseId: ej.id,
            exerciseName: ej.nombre,
            serie: s,
            peso: pesoHoy,
            reps,
            fecha: fecha.toISOString(),
            dia,
            dayId: sesion.dayId,
          });
          seriesTotales++;
          escritas++;
        }
      }

      batch.set(col('gym_history').doc(), {
        dayId: sesion.dayId,
        dayName: sesion.nombre,
        exercises: sesion.ejercicios.length,
        seconds: 3300 + Math.floor(Math.random() * 900),
        completedAt: fecha.toISOString(),
      });
    }

    await batch.commit();
  }

  // ---------- RÉCORDS ----------
  // Se recalculan a partir de las series escritas
  const series = await col('set_logs').get();
  const porEjercicio = {};
  series.docs.forEach((d) => {
    const s = d.data();
    const r = (porEjercicio[s.exerciseId] ??= {
      exerciseName: s.exerciseName,
      maxPeso: 0, repsDelMaxPeso: 0, max1RM: 0,
      maxVolumenSerie: 0, maxReps: 0,
    });
    const unaRM =
      s.reps === 1
        ? s.peso
        : (s.peso * (1 + s.reps / 30) + (s.peso * 36) / (37 - s.reps)) / 2;

    if (s.peso > r.maxPeso) { r.maxPeso = s.peso; r.repsDelMaxPeso = s.reps; }
    if (unaRM > r.max1RM) r.max1RM = +unaRM.toFixed(1);
    if (s.peso * s.reps > r.maxVolumenSerie) r.maxVolumenSerie = s.peso * s.reps;
    if (s.reps > r.maxReps) r.maxReps = s.reps;
  });

  const batch = db.batch();
  for (const [id, r] of Object.entries(porEjercicio)) {
    batch.set(col('exercise_records').doc(id), {
      ...r,
      actualizado: new Date().toISOString(),
    });
  }
  await batch.commit();

  console.log(`\n${escritas} documentos escritos`);
  console.log(`${Object.keys(porEjercicio).length} récords calculados`);
  console.log(`Peso de ${PESO_INICIAL} a ${peso.toFixed(1)} kg en ${DIAS} días`);
  console.log(`\nEn la app: Nutrición → Progreso. El motor ya tiene datos.`);
  console.log(`Pon tu objetivo en ${OBJETIVO_KCAL} kcal para ver la sugerencia.`);
}

async function main() {
  console.log(`\nUsuario: ${uid}\n`);
  console.log('Limpiando datos anteriores…');
  await vaciar();

  if (borrar) {
    console.log('\nUsuario limpio\n');
    process.exit(0);
  }

  console.log(`\nGenerando ${DIAS} días de datos…`);
  await poblar();
  process.exit(0);
}

main().catch((e) => {
  console.error('Error:', e);
  process.exit(1);
});
