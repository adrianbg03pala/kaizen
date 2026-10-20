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

// Escribe unicamente el historico de pasos, sin tocar comidas, pesajes ni
// entrenamientos. Sirve para completar una cuenta ya poblada sin que cambien
// las cifras que ya se hayan usado en una captura.
const soloPasos = process.argv.includes('--pasos');

if (!uid) {
  console.error('Uso: node poblar_demo.js <uid> [--borrar] [--pasos]');
  process.exit(1);
}

initializeApp({ credential: cert(JSON.parse(fs.readFileSync(CLAVE, 'utf8'))) });
const db = getFirestore();

const DIAS = 21;

// El peso termina en 80,0 kg el dia de hoy, que es el que el usuario de
// demostracion declara en el cuestionario: 80 kg, 180 cm, 22 anos.
// 81,21 - 22 dias x 0,055 = 80,0
const PESO_INICIAL = 81.21;
const OBJETIVO_KCAL = 2800;

// Las raciones base del catalogo suman unas 1.846 kcal al dia, que es poco
// para alguien de 80 kg que entrena cuatro dias por semana. Se escalan para
// que la ingesta media ronde las 2.585 kcal.
//
// Con esa ingesta y una bajada de 0,055 kg al dia, el balance energetico da
// un gasto real de unas 3.000 kcal, por encima de las 2.821 que estima
// Mifflin-St Jeor. El motor adaptativo propone entonces subir el objetivo,
// que es justo lo que el apartado 7.6.4 de la memoria explica: la formula
// teorica se queda corta y los datos reales la corrigen.
// El valor esta calibrado contra la ejecucion real: con 1,40 la ingesta media
// quedaba en 2.576 kcal y el motor estimaba un gasto de 2.858, a solo 37 kcal
// del objetivo teorico de 2.821, por debajo del umbral de 50 que hace falta
// para que proponga un cambio. Con 1,47 la ingesta sube a unas 2.700 kcal, el
// gasto estimado a unas 2.990 y la sugerencia aparece con unas 165 kcal de
// diferencia, lejos tanto del umbral como del tope de 250.
const ESCALA_RACION = 1.47;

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

// ---------------------------------------------------------------------------
//  SESIONES DE GIMNASIO
// ---------------------------------------------------------------------------
//
// El historico NO se inventa: se construye sobre la rutina que el motor le ha
// generado al propio usuario, leyendola de users/{uid}/gym_plans. Asi los
// ejercicios del historico son los mismos que aparecen en la pantalla de
// entrenamiento, y funcionan tanto el autorrelleno a partir de la ultima
// sesion como la deteccion de marcas personales.
//
// Si no hay rutina todavia, el script avisa y se salta el bloque de gimnasio.

/// Carga desde Firestore el plan activo y el catalogo de ejercicios, y
/// devuelve una lista de sesiones lista para poblar.
async function cargarSesiones(col) {
  const planes = await col('gym_plans').get();
  if (planes.empty) return null;

  const doc =
    planes.docs.find((d) => d.data().active === true) ?? planes.docs[0];
  const dias = doc.data().days ?? [];
  if (dias.length === 0) return null;

  // Catalogo: id -> ficha, para sacar el nombre y el tipo de cada ejercicio
  const cat = {};
  const snap = await db.collection('ejercicios').get();
  snap.docs.forEach((d) => (cat[d.id] = d.data()));

  return dias.map((dia) => ({
    dayId: dia.dayId,
    nombre: dia.name,
    ejercicios: (dia.exercises ?? []).map((e) => {
      const ficha = cat[e.exerciseId] ?? {};
      return {
        id: e.exerciseId,
        nombre: ficha.nombre ?? e.exerciseId,
        peso: pesoDePartida(e.exerciseId, ficha),
        reps: e.reps ?? 10,
        series: e.series ?? 3,
      };
    }),
  }));
}

/// Peso inicial verosimil para un usuario intermedio de 80 kg.
///
/// No hay forma de saber cuanto levanta alguien, asi que se estima por grupo
/// muscular y se corrige segun el ejercicio sea compuesto o de aislamiento y
/// segun el material que emplee. Solo tiene que resultar creible en una
/// captura, y progresa semana a semana como en la realidad.
function pesoDePartida(id, ficha) {
  const musculo = (ficha.musculos ?? ['general'])[0];
  const base = {
    cuadriceps: 90, isquiotibiales: 70, 'glúteos': 60, gluteos: 60,
    pantorrillas: 70, espalda_dorsal: 60, trapecio: 40, pecho: 60,
    hombros: 35, biceps: 25, triceps: 25, antebrazo: 15,
    core: 20, oblicuos: 20,
  }[musculo] ?? 30;

  const equipo = ficha.equipamiento ?? [];
  let peso = base;

  if (ficha.tipo === 'aislamiento') peso *= 0.45;
  if (equipo.some((x) => String(x).startsWith('mancuerna'))) peso *= 0.4;
  if (equipo.some((x) => String(x).startsWith('maquina'))) peso *= 1.1;
  if (equipo.includes('polea') || equipo.includes('poleas')) peso *= 0.6;

  // Sin carga externa: dominadas, fondos, plancha y similares
  const corporal =
    equipo.length === 0 ||
    equipo.every((x) => ['barra_dominadas', 'paralelas', 'esterilla'].includes(x));
  if (corporal) return 0;

  // Redondeo al disco de 2,5 kg, que es como se carga una barra
  return Math.max(5, Math.round(peso / 2.5) * 2.5);
}

const COLECCIONES = [
  'food_log', 'food_recent', 'water_log', 'weight_log',
  'set_logs', 'exercise_records', 'gym_history', 'recipe_log',
  'pasos_log',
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

  const SESIONES = await cargarSesiones(col);
  if (!SESIONES) {
    console.log(
      '\nAVISO: este usuario no tiene rutina generada todavia.\n' +
      'Termina el cuestionario en la aplicacion y vuelve a ejecutar esto,\n' +
      'o el historico de gimnasio quedara vacio.\n'
    );
  } else {
    console.log(
      `Rutina encontrada: ${SESIONES.length} dias, ` +
      `${SESIONES.reduce((n, s) => n + s.ejercicios.length, 0)} ejercicios`
    );
  }

  // Dias de la semana en que entrena, segun cuantos dias tenga la rutina.
  // Se dejan descansos repartidos en lugar de encadenarlos todos seguidos.
  const CALENDARIO = {
    1: [2], 2: [2, 5], 3: [1, 3, 5], 4: [1, 2, 4, 5],
    5: [1, 2, 3, 5, 6], 6: [1, 2, 3, 4, 5, 6], 7: [0, 1, 2, 3, 4, 5, 6],
  }[SESIONES?.length ?? 0] ?? [];

  let escritas = 0;
  let kcalTotales = 0;
  let peso = PESO_INICIAL;

  for (let i = DIAS; i >= 0; i--) {
    const fecha = hace(i);
    const dia = clave(fecha);
    const batch = db.batch();

    // ---------- COMIDAS ----------
    // Come algo menos de su gasto, con variación natural entre días
    const factor = ESCALA_RACION * (1 + ruido(0.12));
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
        kcalTotales += Math.round((a.kcal * g) / a.g);
        escritas++;
      }
    }

    // ---------- PASOS ----------
    // Solo los dias anteriores a hoy. El numero grande de la tarjeta sale
    // del sensor del movil, no de aqui, asi que escribir el dia de hoy
    // dejaria la barra de hoy con un valor que no se corresponderia con la
    // cifra de arriba. Lo de hoy lo escribe la propia aplicacion en cuanto
    // el sensor cuenta algo.
    if (i > 0) {
      const finde = [0, 6].includes(fecha.getDay());
      // Entre semana por encima del objetivo de 10.000 y los findes por
      // debajo, para que la fila de barras tenga dias cumplidos en verde y
      // dias sin cumplir en gris, en lugar de salir toda del mismo color.
      const base = finde ? 7400 : 11300;
      batch.set(col('pasos_log').doc(dia), {
        dia,
        pasos: Math.max(1500, Math.round(base + ruido(2600))),
        fecha: fecha.toISOString(),
      });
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
    const diaSemana = fecha.getDay();
    if (SESIONES && CALENDARIO.includes(diaSemana)) {
      const sesion = SESIONES[CALENDARIO.indexOf(diaSemana)];
      const semana = Math.floor((DIAS - i) / 7);
      let seriesTotales = 0;

      for (const ej of sesion.ejercicios) {
        // Progresión: sube algo de peso cada semana. Los ejercicios sin carga
        // externa se quedan a cero y progresan en repeticiones, no en peso.
        const pesoHoy = ej.peso === 0
            ? 0
            : ej.peso + semana * (ej.peso > 50 ? 2.5 : 1.25);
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
  const mediaKcal = Math.round(kcalTotales / (DIAS + 1));
  console.log(`Ingesta media de ${mediaKcal} kcal al día`);
  console.log(
    `Gasto real que deberia estimar el motor: ` +
    `${Math.round(mediaKcal + (0.055 * 7700))} kcal al día`
  );
  console.log(`\nEn la app: Nutrición → Progreso. El motor ya tiene datos.`);
}

/// Rellena solo pasos_log, dejando el resto de la cuenta como estaba.
async function poblarSoloPasos() {
  const col = (n) => db.collection('users').doc(uid).collection(n);

  const viejos = await col('pasos_log').get();
  if (!viejos.empty) {
    const b = db.batch();
    viejos.docs.forEach((d) => b.delete(d.ref));
    await b.commit();
    console.log(`pasos_log: ${viejos.size} borrados`);
  }

  const batch = db.batch();
  let n = 0;
  for (let i = DIAS; i >= 1; i--) {
    const fecha = hace(i);
    const dia = clave(fecha);
    const finde = [0, 6].includes(fecha.getDay());
    const base = finde ? 7400 : 11300;
    batch.set(col('pasos_log').doc(dia), {
      dia,
      pasos: Math.max(1500, Math.round(base + ruido(2600))),
      fecha: fecha.toISOString(),
    });
    n++;
  }
  await batch.commit();

  console.log(`\n${n} días de pasos escritos, de ayer hacia atrás`);
  console.log('El dia de hoy no se escribe: ese numero sale del sensor del');
  console.log('movil, y la aplicacion lo guarda sola en cuanto cuenta algo.');
}

async function main() {
  console.log(`\nUsuario: ${uid}\n`);

  if (soloPasos) {
    console.log('Solo pasos: no se toca nada mas.');
    await poblarSoloPasos();
    process.exit(0);
  }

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
