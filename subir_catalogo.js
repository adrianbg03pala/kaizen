/**
 * Sube ejercicios_catalogo.json a Firestore (colección "ejercicios").
 *
 *   node subir_catalogo.js
 *
 * Borra los ejercicios que ya no estén en el JSON y actualiza el resto,
 * así que se puede ejecutar tantas veces como haga falta.
 */

import { initializeApp, cert } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import fs from 'fs';

const CLAVE = './serviceAccountKey.json';
const CATALOGO = './ejercicios_catalogo.json';

if (!fs.existsSync(CLAVE)) {
  console.error('No encuentro serviceAccountKey.json');
  process.exit(1);
}
if (!fs.existsSync(CATALOGO)) {
  console.error('No encuentro ejercicios_catalogo.json');
  console.error('   Ejecuta antes:  python generar_catalogo.py');
  process.exit(1);
}

initializeApp({ credential: cert(JSON.parse(fs.readFileSync(CLAVE, 'utf8'))) });
const db = getFirestore();

const ejercicios = JSON.parse(fs.readFileSync(CATALOGO, 'utf8'));

const musculos = {
  pecho: { nombre: 'Pecho', esFrente: true },
  espalda_dorsal: { nombre: 'Espalda', esFrente: false },
  espalda_baja: { nombre: 'Lumbares', esFrente: false },
  hombros: { nombre: 'Hombros', esFrente: true },
  trapecio: { nombre: 'Trapecio', esFrente: false },
  biceps: { nombre: 'Bíceps', esFrente: true },
  triceps: { nombre: 'Tríceps', esFrente: false },
  antebrazo: { nombre: 'Antebrazo', esFrente: true },
  cuadriceps: { nombre: 'Cuádriceps', esFrente: true },
  isquiotibiales: { nombre: 'Femoral', esFrente: false },
  'glúteos': { nombre: 'Glúteos', esFrente: false },
  aductores: { nombre: 'Aductores', esFrente: true },
  abductores: { nombre: 'Abductores', esFrente: false },
  pantorrillas: { nombre: 'Gemelos', esFrente: false },
  core: { nombre: 'Abdomen', esFrente: true },
  oblicuos: { nombre: 'Oblicuos', esFrente: true },
};

async function subir() {
  console.log(`\nCatálogo: ${ejercicios.length} ejercicios\n`);

  // ---------- músculos ----------
  let batch = db.batch();
  for (const [id, datos] of Object.entries(musculos)) {
    batch.set(db.collection('musculos').doc(id), { id, ...datos });
  }
  await batch.commit();
  console.log(`Músculos: ${Object.keys(musculos).length}`);

  // ---------- limpiar los que sobran ----------
  const idsNuevos = new Set(ejercicios.map((e) => e.id));
  const actuales = await db.collection('ejercicios').get();
  let borrados = 0;

  batch = db.batch();
  for (const doc of actuales.docs) {
    if (!idsNuevos.has(doc.id)) {
      batch.delete(doc.ref);
      borrados++;
    }
  }
  if (borrados > 0) {
    await batch.commit();
    console.log(`Borrados ${borrados} ejercicios obsoletos`);
  }

  // ---------- subir en tandas de 400 ----------
  const ahora = new Date().toISOString();
  for (let i = 0; i < ejercicios.length; i += 400) {
    const tanda = ejercicios.slice(i, i + 400);
    const b = db.batch();
    for (const ej of tanda) {
      b.set(db.collection('ejercicios').doc(ej.id), {
        ...ej,
        fechaCreacion: ahora,
      });
    }
    await b.commit();
    console.log(`Subidos ${i + 1}–${i + tanda.length}`);
  }

  // ---------- resumen ----------
  const porMusculo = {};
  for (const e of ejercicios) {
    for (const m of e.musculos) porMusculo[m] = (porMusculo[m] || 0) + 1;
  }
  console.log('\nEjercicios por músculo:');
  Object.entries(porMusculo)
    .sort((a, b) => b[1] - a[1])
    .forEach(([m, n]) => console.log(`   ${m.padEnd(18)} ${n}`));

  console.log('\nCatálogo actualizado en Firestore\n');
  process.exit(0);
}

subir().catch((e) => {
  console.error('Error:', e);
  process.exit(1);
});
