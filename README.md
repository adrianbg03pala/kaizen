# KAIZEN

Aplicación móvil para la planificación personalizada del entrenamiento y la nutrición,
desarrollada con Flutter y Firebase.

Trabajo Fin de Grado — Grado en Ingeniería Informática de Servicios y Aplicaciones,
Escuela de Ingeniería Informática de Segovia, Universidad de Valladolid.

**Autor:** Adrián Blanco García · **Tutora:** Amelia García Garrosa · Curso 2026

---

## Descripción

KAIZEN unifica en una sola aplicación tres ámbitos que el mercado actual ofrece de forma
fragmentada: el seguimiento de carreras, el entrenamiento de fuerza en gimnasio y el
control nutricional. Los tres módulos comparten un mismo perfil de usuario, de modo que
los objetivos calóricos se ajustan a la actividad registrada y el plan de entrenamiento se
adapta al material y la disponibilidad reales de cada persona.

## Funcionalidades

**Carreras**

- Registro de actividad mediante GPS con cálculo de distancia, ritmo y duración.
- Ejecución en segundo plano mediante un servicio en primer plano de Android, de forma que
  el seguimiento continúa con la pantalla apagada.
- Indicaciones por voz durante la sesión.
- Planes progresivos de 5K y 10K.

**Musculación**

- Cuestionario inicial de días disponibles, material, nivel, objetivo y grupos musculares.
- Generación automática de rutinas a partir de un catálogo de 141 ejercicios, con reparto
  por grupos musculares, priorización de ejercicios compuestos y prevención de repetición
  de patrones de movimiento.
- Registro de series con peso y repeticiones, autorrelleno a partir del histórico y
  detección de récords personales.
- Estimación de una repetición máxima (1RM) mediante el promedio de las fórmulas de Epley
  (1985) y Brzycki (1993).
- Sustitución de ejercicios por alternativas equivalentes.

**Nutrición**

- Búsqueda de alimentos sobre la base de datos de Open Food Facts.
- Escaneo de códigos de barras EAN-13, EAN-8 y UPC.
- Catálogo propio de 76 alimentos y 81 recetas con macronutrientes por ración.
- Recomendador de recetas basado en contenido, ponderado por objetivo calórico, aporte
  proteico, variedad e ingredientes disponibles.
- Ajuste adaptativo del objetivo calórico a partir de la tendencia real de peso, estimada
  por regresión lineal sobre una media móvil exponencial.
- Registro de agua y de peso corporal.

## Arquitectura

Arquitectura en capas con patrón repositorio:

```
lib/
├── core/
│   ├── data/          Catálogos estáticos (alimentos, recetas, planes)
│   ├── models/        Entidades de dominio y serialización
│   ├── providers/     Estado de la aplicación (Riverpod)
│   ├── services/      Lógica de negocio y acceso a Firestore
│   ├── theme/         Temas claro y oscuro
│   ├── utils/         Utilidades transversales
│   └── widgets/       Componentes de interfaz reutilizables
├── features/          Un módulo por área funcional
│   ├── auth/  gym/  home/  nutrition/  onboarding/  plan/  profile/  running/
└── routes/            Definición de rutas (GoRouter)
```

La capa de servicios encapsula todo el acceso a Firestore, de manera que la interfaz nunca
consulta la base de datos directamente.

## Tecnologías

| Componente | Tecnología |
|---|---|
| Framework | Flutter 3.35.7 / Dart 3 |
| Interfaz | Material Design 3 |
| Estado | Riverpod 2.4 |
| Navegación | GoRouter 13 |
| Autenticación | Firebase Auth con Google Sign-In |
| Base de datos | Cloud Firestore |
| Geolocalización | geolocator 9.0 |
| Escaneo | mobile_scanner 5.2 |
| Síntesis de voz | flutter_tts 4.2 |
| Datos nutricionales | API de Open Food Facts |

Plataforma objetivo: Android (minSdk 24, targetSdk 36).

## Puesta en marcha

> **Aviso sobre el inicio de sesión.** El acceso se realiza exclusivamente mediante cuenta
> de Google, y Google solo lo autoriza si la huella SHA-1 de la clave que firma el paquete
> está registrada en el proyecto de Firebase. Un APK compilado en otro equipo se genera e
> instala sin errores pero **no permite iniciar sesión**, porque su firma es distinta. Para
> probar la aplicación debe emplearse el paquete entregado con la memoria, o bien registrar
> la propia huella según el paso 2.

Requisitos: Flutter 3.35 o superior, Node.js 18 o superior y un proyecto de Firebase con
Authentication y Firestore habilitados.

```bash
# 1. Dependencias
flutter pub get

# 2. Configuración de Firebase
#    Colocar google-services.json en android/app/
#    Registrar la huella SHA-1 en la consola de Firebase

# 3. Reglas de seguridad
#    Publicar el contenido de firestore.rules en la consola de Firebase

# 4. Catálogo de ejercicios
npm install
node subir_catalogo.js

# 5. Ejecución
flutter run
```

## Pruebas

```bash
flutter test
```

El proyecto incluye 110 pruebas unitarias distribuidas en cuatro conjuntos:

| Fichero | Pruebas | Cobertura |
|---|---|---|
| `test/nutricion_test.dart` | 57 | Objetivo calórico, ajuste adaptativo, macronutrientes, recomendador de recetas, catálogo, despensa y lista de la compra |
| `test/parser_carreras_test.dart` | 21 | Analizador de las sesiones de carrera y coherencia de los seis planes |
| `test/generador_rutinas_test.dart` | 16 | Generador de rutinas, sustitución de ejercicios y normalización de texto |
| `test/estimador_1rm_test.dart` | 16 | Fórmulas de estimación de 1RM, registro de series y detección de récords |

Las pruebas cubren los componentes con lógica propia, que son los que no dependen de la
red, de sensores ni de la base de datos. No hay pruebas de interfaz ni de integración.

## Scripts auxiliares

| Script | Función |
|---|---|
| `generar_catalogo.py` | Enriquece `ejercicios_completos.json` (95 ejercicios) y produce `ejercicios_catalogo.json` (141), añadiendo patrón de movimiento, tipo, entorno y prioridad |
| `generar_recetas.py` | Genera `lib/core/data/food_catalog.dart` (76 alimentos, 81 recetas) |
| `subir_catalogo.js` | Sube el catálogo de ejercicios a Firestore |
| `poblar_demo.js` | Genera datos de demostración para un usuario |
| `get_sha1_fixed.bat` | Obtiene la huella SHA-1 del keystore de depuración, necesaria para registrar la aplicación en Firebase y habilitar Google Sign-In |

Los scripts de Node requieren un fichero `serviceAccountKey.json` con credenciales de
administrador de Firebase. Dicho fichero está excluido del control de versiones y no debe
publicarse.

## Compilación

```bash
flutter build apk --release    # APK de distribución directa
```

## Licencia

Trabajo académico de carácter docente. Todos los derechos reservados por el autor.

El código se publica con fines de evaluación académica. Los catálogos de ejercicios,
alimentos y recetas son de elaboración propia. La información nutricional de los productos
envasados procede de Open Food Facts, base de datos abierta bajo licencia Open Database
License (ODbL).
