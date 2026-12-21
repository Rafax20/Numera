# Receta Maestra de Desarrollo — Numera

> **Propósito de este documento:** Servir como especificación técnica única (*single source of truth*) para desarrollar, escalar y mantener un videojuego interactivo de matemáticas y agilidad mental para **todas las edades y niveles escalables** en **Godot 4.x estable**, evitando inconsistencias, deuda técnica y regresiones cada vez que una IA o un desarrollador agregue nuevas funciones.

---

## 0. Identidad del Proyecto y Política *Clean-Room*

### 0.1 Regla de independencia intelectual
Este proyecto nace como una **obra nueva e independiente** frente a la tesis `El_Camino_Matematico` (URBE). Las ideas pedagógicas y mecánicas generales de juego (tablero con avance por dado y bifurcación, minijuegos por arquetipos, dificultad adaptativa, álbum coleccionable, logros y panel docente) **sí pueden servir como inspiración conceptual**. En cambio, **todo lo protegible como expresión concreta debe crearse desde cero**:

| Se puede conservar (concepto / género) | Debe crearse 100% nuevo (*clean-room*) |
|---|---|
| Tablero de casillas con dado y atajo/bifurcación | Código fuente completo en GDScript 4 y escenas `.tscn` |
| Arquetipos de minijuegos (objetivos, balanza, pares, clasificación, exploración, laboratorio, decisión) | Título comercial, marca, logo y textos narrativos |
| Dificultad adaptativa por precisión y tiempo | Universo visual, sprites, fondos, íconos y paleta de color |
| Sistema de monedas, sobres y álbum coleccionable | Mascota/tutor guía (sin usar el nombre ni diseño de proyectos previos) |
| Examen final de cierre y tabla de logros | Banco de retos y preguntas redactado desde cero (enunciados, pistas, explicaciones y nuevos temas) |
| Panel docente / de progreso con KPIs y árbol de diagnóstico | Colección de láminas o insignias 100% original (evitar ligas, escudos o jugadores reales de terceros) |
| Filosofía de accesibilidad clara y tutorial guiado | Música, efectos de sonido, locuciones y videos tutoriales |

> **Nota legal práctica:** Antes de publicar comercialmente, revisa el acta de entrega y el reglamento de propiedad intelectual de tu universidad para confirmar el alcance exacto de la cesión sobre el proyecto de tesis. Al trabajar en *clean-room* (repositorio nuevo, código nuevo, arte nuevo, temática nueva y cero marcas de terceros), eliminas los puntos reales de fricción en Steam y en derechos de autor.

### 0.2 Ficha de identidad (Fase 0 — `Numera`)

| Campo | Valor actual |
|---|---|
| Nombre comercial | **Numera** *(confirmado: 1 palabra, universal ES/EN, sin etiqueta de "primaria")* |
| Asignatura principal | **Matemáticas** (aritmética, cálculo mental, fracciones, proporcionalidad/regla de tres, lógica y agilidad numérica) |
| Público objetivo | **Todas las edades y niveles escalables** (bandas `level_band` aisladas; sin etiquetas infantiles en el título ni en el menú principal) |
| Mundo 1 / Ambientación | **Dinosaurios / Valle Prehistórico** *(arquitectura multi-mundo escalable; ambientación original de selva y parque prehistórico, sin usar marcas ni logos de terceros como Jurassic Park)* |
| Dirección visual | **2.5D Híbrido — Aventura ilustrada colorida para todas las edades** *(confirmado: tablero/diorama 3D estilizado + dado 3D físico + UI, pizarra y minijuegos 2D súper claros; referentes de tono: Bloons TD 6, Kingdom Rush, Slime Rancher, Dave the Diver)* |
| Mascota / Tutor guía | **Mia** *(confirmado: tutora virtual original con nueva voz pregrabada offline empaquetada localmente en `assets/audio/voices/`, distinta a proyectos previos)* |
| Temática del álbum coleccionable (100% original) | **Dinosaurios y fósiles originales** *(confirmado: láminas ilustradas 100% originales con carga diferida por página; cero marcas ni personajes de terceros)* |
| Plataformas objetivo | Steam (Windows / Linux) + opcional Web / Itch.io |
| Idioma base | Español e Inglés (alta portabilidad internacional gracias a la notación numérica; arquitectura preparada para i18n) |

### 0.3 Propuestas listas para elegir

| Opción | Asignatura | Título tentativo | Coleccionable original | Adaptación de los 7 arquetipos de minijuegos |
|---|---|---|---|---|
| **A** | Ciencias Naturales | *Expedición Terra* | Especies y biomas ilustrados originales | Balanza de ecosistemas, circuitos de energía renovable, clasificador de seres vivos/reciclaje, laboratorio de mezclas y estados de la materia, explorador de hábitats, piloto de dron/submarino, captura de objetivos científicos |
| **B** | Lenguaje y Lectoescritura | *La Isla de las Palabras* | Criaturas literarias y reliquias de lectura | Balanza de sílabas/sinónimos, circuitos de oraciones y conectores, clasificador gramatical, laboratorio de comprensión lectora, buscador de palabras ocultas, piloto de biblioteca mágica, objetivos contra errores ortográficos |
| **C** | Geografía, Historia y Cultura | *Crónicas del Mapa* | Inventos, maravillas y sellos de explorador | Balanza cronológica, circuitos de inventos/fechas/países, clasificador por continentes o épocas, laboratorio de líneas de tiempo, explorador de reliquias, piloto de globo aerostático, objetivos de banderas/capitales (sin marcas registradas) |
| **D** | Inglés para Primaria | *Misión Bilingüe* | Postales y objetos ilustrados del mundo | Balanza palabra-significado, circuitos español-inglés, clasificador de vocabulario por categoría, laboratorio de armado de frases, buscador de objetos con pista en inglés, piloto de decisiones rápidas, objetivos de verbos/traducción |

### 0.4 Dirección elegida: Matemáticas Escalables para Todas las Edades

El juego centra su propuesta en **Matemáticas y agilidad mental para todo público**, sin etiquetarse como "de primaria", para que niños, jóvenes y adultos puedan practicar sin presión. Además, el contenido se diseña en **dos ejes independientes** para crecer con facilidad sin reescribir código:

1. **`level_band` (Banda / Nivel elegido por el jugador):** se define en `res://data/curriculum/bands.json`. Cada banda agrupa sus propios temas, rangos numéricos y umbrales de tiempo, y puede mapearse internamente a un grado escolar (opcional en el Panel Docente) sin mostrar etiquetas infantiles en el menú principal.
   - *Ejemplo de escalabilidad progresiva:* empezar en Fase 2 con 2 bandas iniciales (ej. `band_1` equivalente a 1.º grado con sumas/restas simples y `band_4` equivalente a 4.º grado con las 4 operaciones) y luego sumar `band_2`, `band_3`, `band_5`, `band_6` o `band_pro` (fracciones, potencias, porcentajes, lógica) **solo agregando archivos JSON**.
2. **`difficulty` (`0`, `1`, `2` dentro de cada banda):** ajustada en tiempo real por `AdaptiveEngine` según aciertos, errores y velocidad de respuesta.

| ID del minijuego | Mecánica base | Adaptación concreta para Matemáticas (100% *clean-room*) |
|---|---|---|
| `arcade_targets` | Impactar / elegir objetivo en movimiento | Seleccionar el resultado correcto entre objetivos móviles antes de que crucen la pantalla |
| `balance_scale` | Equilibrar o seleccionar equivalencia | Equilibrar una balanza eligiendo el valor o expresión numérica equivalente |
| `circuit_match` | Conectar pares | Conectar pares de expresiones matemáticas ↔ resultados correctos en un tablero de nodos |
| `conveyor_sort` | Clasificar antes del límite | Clasificar operaciones o números según su resultado o propiedad (par/impar, múltiplo, rango) antes del límite |
| `explorer_hunt` | Exploración interactiva y pasos | Recorrer un escenario interactivo resolviendo desafíos numéricos guiados paso a paso (con pizarra de apoyo) |
| `lab_builder` | Construcción / secuencia guiada | Resolver problemas de proporcionalidad, regla de tres o secuencias numéricas por etapas |
| `cockpit_choice` | Decisión rápida de bifurcación | Elegir la compuerta con el cálculo correcto en la casilla de bifurcación para desbloquear el atajo del tablero |

### 0.5 Dirección de arte: 2.5D Híbrido colorido para todas las edades (sin estilo preescolar)

El apartado visual aplica un enfoque **2.5D Híbrido** (diorama 3D estilizado para el tablero + paneles y minijuegos 2D de lectura nítida), cumpliendo cuatro reglas:

1. **Paleta natural y equilibrada:** tonos base cálidos y orgánicos (verdes selva, ámbar/arena, terracota, azul cielo suave, madera y piedra), reservando los colores vibrantes únicamente para botones, recompensas y focos interactivos (evitar primarios chillones al 100% de saturación).
2. **Estilo "aventura ilustrada / cartoon limpio":** fondos con profundidad por capas (follaje, rocas, fósiles, cielo) y dinosaurios expresivos pero pulidos, al nivel de tono visual de *Kingdom Rush*, *Bloons TD 6*, *Slime Rancher* o *Dave the Diver*.
3. **Interfaz (UI) moderna y de alto contraste:** tipografía profesional legible, paneles limpios y cero tono condescendiente o infantilizante.
4. **Originalidad total:** prohibido usar nombres, siluetas icónicas, logotipos o tipografías de franquicias cinematográficas o parques temáticos; todos los dinosaurios, fondos e insignias deben ser originales.

### 0.6 Dimensión confirmada: 2.5D Híbrido (Arquitectura de presentación)

**Decisión oficial (`ADR-008`):** **Numera** utiliza **2.5D Híbrido** como arquitectura visual para maximizar impacto en Steam sin multiplicar el costo de producción 3D:

- **Capa 3D estilizada (`Node3D` + `Camera3D` inclinada + iluminación cálida):** tablero diorama del Valle Prehistórico (`Path3D` + `PathFollow3D`), `DirectionalLight3D`/`WorldEnvironment`, ficha/explorador, vegetación y dinosaurios *low-poly* en `.glb` (`res://assets/models_3d/`) y **dado 3D** con física o animación física controlada.
- **Capa 2D de alta legibilidad (`CanvasLayer` / `Control`):** HUD, menús, selector de bandas/prerrequisitos, pizarra borrador, examen final y los 7 minijuegos base (con opción futura de incorporar micro-escenas 3D vía `SubViewport` sin cambiar los contratos).
- **Flujo de activos 3D recomendado:** exportar siempre desde Blender (o packs con licencia CC0/comercial) en formato **`.glb` (glTF 2.0 binario)** dentro de `res://assets/models_3d/`, con mallas ligeras (*low-poly* estilizado) y materiales compatibles con `GL Compatibility`.

**Comparativa de referencia (por qué elegimos 2.5D):**

| Enfoque | Qué incluye | Pros | Contras / Costo |
|---|---|---|---|
| **2D ilustrado** | Tablero, personajes y minijuegos 2D con capas de paralaje | Desarrollo muy rápido, lectura matemática perfecta, ligero en PC/Web | Menor impacto visual de profundidad en capturas/tráiler de Steam |
| **2.5D Híbrido *(ELEGIDO)*** | Tablero/diorama **3D estilizado** (como *Mario Party* / isla de dinosaurios con cámara inclinada y dado 3D) + HUD, pizarra y retos **2D súper claros** | Gran presencia visual en Steam sin sacrificar legibilidad matemática ni disparar el tiempo de arte 3D | Requiere aprender fundamentos básicos de escenas 3D en Godot (`Camera3D`, `DirectionalLight3D`, `Path3D`, `.glb`) |
| **3D completo** | Tablero y los 7 minijuegos en `Node3D` con cámara dinámica y física 3D | Máxima inmersión 3D | Multiplica el costo de modelado, *rigging*, animaciones y QA |

> **Regla arquitectónica:** Los contratos `MinigameBase`, `QuestionData`, `ContentRepository`, `AdaptiveEngine`, `PrerequisiteValidator` y `PersistenceService` son independientes de la dimensión visual. Todo minijuego puede evolucionar gradualmente para montar un `SubViewport` 3D bajo el HUD 2D sin romper contratos.

---

## 1. Lecciones Aprendidas (Auditoría → Estándar de `Nuevo_Juego`)

Esta tabla resume los problemas estructurales detectados al auditar `El_Camino_Matematico` y define la regla obligatoria que evita repetirlos:

| Área | Problema observado en el proyecto anterior | Estándar obligatorio en `Nuevo_Juego` |
|---|---|---|
| **Secretos y autenticación** | Claves hardcodeadas de servicios externos en scripts cliente y autenticación consultando contraseñas en texto plano por parámetros GET. | **Cero secretos en el repo.** Solo `.env.example` como plantilla. Para IA/TTS en producción, usar pasarela/proxy backend. En Steam/PC el juego es *offline-first* sin login obligatorio; si se agrega Modo Aula opcional, usar Supabase Auth o hashes (`bcrypt`/`argon2`) + políticas RLS. |
| **God-objects y carga en RAM** | Un solo autoload concentraba sesión, estado de tablero, examen, filtros de preguntas y precargaba más de 100 imágenes del álbum en RAM al arrancar. | **7 autoloads pequeños (<250 líneas c/u)** con responsabilidad única. El catálogo del álbum guarda solo metadatos/rutas y las texturas se cargan de forma diferida (*lazy loading*) únicamente para la página abierta. |
| **Inconsistencia en minijuegos** | Mezcla de nodos raíz (`Control` y `Node2D`), lógica de HUD/corazones/pizarra/carga de texturas duplicada en cada minijuego y hasta 4 esquemas distintos de preguntas en bancos de respaldo internos. | Todos los minijuegos heredan de `MinigameBase` (`Control`), reutilizan `MinigameHUD`, `Scratchpad` e `InstructionBanner`, y consumen únicamente `QuestionData` desde `ContentRepository`. |
| **Tablero monolítico** | Un script superior a 1.100 líneas con 4 diccionarios de casillas hardcodeados, minijuegos acoplados dentro de la escena y una escena de tablero v1 abandonada conviviendo con la v2. | Tablero **data-driven** definido por `BoardDefinition` (`.tres`/`.json`), un único tablero activo sin copias huérfanas e instanciación dinámica de minijuegos desde un registro central. |
| **Nomenclatura y rutas** | Mezcla de `PascalCase`, `snake_case`, espacios, tildes y acciones de entrada con paréntesis (`Enviar(Enter)`), frágiles en Linux, SteamPipe y CI/CD. | `snake_case` estricto en ASCII (sin espacios, tildes ni `ñ`) para carpetas, archivos y acciones de entrada. `PascalCase` solo para `class_name`. |
| **Compatibilidad Web y Steam** | Emojis Unicode rotos (`[?]`) en fuentes web, etiquetas hijas bloqueando clics de botones, dependencias de red para voz y desajuste de mayúsculas en CI (`web.zip` vs `Web.zip`). | Fuentes validadas para el conjunto de caracteres usado, **sin emojis Unicode crudos en UI ni prompts de IA**, `MOUSE_FILTER_IGNORE` en textos/iconos dentro de botones, voz pregrabada local con fallback silencioso y nombres exactos sensibles a mayúsculas en pipelines de build. |
| **Acoplamiento de diagnóstico** | Categorías de matemáticas hardcodeadas dentro del panel docente y del árbol de decisión. | `DiagnosticEngine` y `TeacherPanel` iteran dinámicamente sobre los `topic_id` definidos en el currículo JSON activo. |

---

## 2. Stack Tecnológico y Reglas de Godot 4.x (Actualización Continua)

- **Motor:** **Godot 4.x estable** (actualización continua y controlada; no se congela en una subversión fija). La versión activa en uso se registra en `ESTADO_PROYECTO.md`.
- **Protocolo obligatorio al actualizar de versión de Godot 4.x:**
  1. Crear una rama o etiqueta de respaldo en Git (ej. `backup/pre-godot-4.x`) antes de abrir el proyecto con la nueva versión.
  2. Verificar compatibilidad de addons nativos/GDExtension (especialmente **GodotSteam** si ya está integrado) antes de migrar.
  3. Actualizar las *Export Templates* locales y, si existe CI/CD, la URL de descarga del motor y plantillas.
  4. Abrir el proyecto, revisar advertencias/deprecaciones en consola, probar tablero + minijuegos en modo offline y actualizar el campo `Versión activa de Godot` en `ESTADO_PROYECTO.md`.
  5. Evitar depender de APIs experimentales o hacks acoplados a una subversión; encapsular detalles del motor dentro de `core/services/`.
- **Renderer:** `GL Compatibility` (permite compilar para **Steam Windows/Linux** y opcionalmente **Web/Itch.io** sin duplicar shaders).
- **Ventana y escala:** Resolución base `1280x720`, `window/stretch/mode = "canvas_items"`, aspecto `keep` (o `expand` con anclajes bien configurados para pantallas ultrawide / Steam Deck `1280x800`).
- **GDScript 4 estricto:**
  - Tipado estático obligatorio en parámetros, retornos y variables de clase (`var hits: int = 0`, `func start(ctx: MinigameContext) -> void:`).
  - Usar `class_name` para modelos (`Resource`/`RefCounted`) y clases base.
  - Principio **"Señales hacia arriba, llamadas hacia abajo"**: prohíbe `get_parent().get_parent()` o rutas frágiles hacia escenas vecinas.
  - Ninguna escena debe depender de `OS.has_feature` mezclado con lógica de dominio; encapsula diferencias de plataforma en servicios de `core/services/`.
- **Principio *Offline-First* para Steam:**
  - Ninguna pantalla esencial (menú, tablero, minijuegos, álbum, logros, examen) puede bloquearse esperando HTTP.
  - El guardado local funciona inmediatamente con archivos JSON versionados y rotación `.bak` en `user://`.
  - Steamworks (GodotSteam), Supabase (Modo Aula opcional) y Tutor IA son **adaptadores desacoplados** detrás de interfaces.
- **Accesibilidad universal y UX multiplataforma:**
  - Botones grandes, contraste alto y áreas de toque cómodas.
  - Toda etiqueta (`Label`, `RichTextLabel`) o textura (`TextureRect`) dentro de un botón usa `mouse_filter = Control.MOUSE_FILTER_IGNORE`.
  - Soporte para ratón y teclado (flechas/WASD, Enter, Esc); soporte opcional de mando para Steam Deck.
  - Cero emojis Unicode crudos en la interfaz; usa iconos PNG/SVG propios.
- **Control de versiones y secretos:**
  - Mantener `.gitignore` excluyendo `.godot/`, `.env`, `build/`, `export/`, `steam_appid.txt` (en producción) y temporales del SO.
  - Incluir `.env.example` documentando únicamente los nombres de variables de entorno de desarrollo (sin valores reales).

---

## 3. Estructura de Carpetas Exacta y Registro Cerrado de Autoloads

### 3.1 Árbol de carpetas bloqueado (`res://`)

```text
res://
├── AGENTS.md
├── RECETA_DESARROLLO.md
├── ESTADO_PROYECTO.md
├── project.godot
├── .gitignore
├── .env.example
├── core/
│   ├── autoloads/              # EXCLUSIVAMENTE los 7 autoloads oficiales
│   ├── models/                 # Resources/RefCounted tipados (QuestionData, BoardDefinition, etc.)
│   └── services/               # Lógica pura testable (sin UI): validadores, repositorios, adaptadores
├── data/
│   ├── curriculum/             # bands.json + carpetas aisladas: bands/band_1/, bands/band_4/, etc.
│   ├── boards/                 # Multi-mundo: world_01_dino_valley.json y futuros mundos
│   ├── collectibles/           # Catálogo JSON del álbum (rutas lazy, sin preload masivo)
│   └── achievements/           # Catálogo JSON de logros (mapeados a API names de Steam)
├── features/
│   ├── menu/                   # Menú principal, perfiles, selector de tema, ajustes de audio/pantalla
│   ├── board/                  # Tablero data-driven, dado, tutorial guiado, examen final
│   ├── minigames/
│   │   ├── _base/              # MinigameBase.gd, MinigameHUD.tscn, Scratchpad.tscn, InstructionBanner.tscn
│   │   ├── arcade_targets/     # Arquetipo 1: seleccionar/impactar objetivo correcto
│   │   ├── balance_scale/      # Arquetipo 2: equilibrar o elegir el valor que iguala
│   │   ├── circuit_match/      # Arquetipo 3: conectar pares concepto-respuesta
│   │   ├── conveyor_sort/      # Arquetipo 4: clasificar elementos antes del límite
│   │   ├── explorer_hunt/      # Arquetipo 5: exploración interactiva y resolución por pasos
│   │   ├── lab_builder/        # Arquetipo 6: construcción guiada / secuencia / procedimiento
│   │   └── cockpit_choice/     # Arquetipo 7: bifurcación de decisiones rápidas (puerta al atajo)
│   ├── album/                  # Álbum coleccionable lazy-loaded y tienda de sobres
│   ├── achievements/           # Vitrina de logros + notificación toast
│   ├── teacher_panel/          # Panel docente con KPIs, gráficos y árbol diagnóstico (opcional)
│   ├── tutorials/              # Tutoriales interactivos o en video
│   └── tutor_ai/               # Pistas determinísticas offline + conector opcional a proxy IA
├── ui/
│   ├── theme/                  # Theme global, StyleBox compartidos, tipografías
│   └── components/             # Modales base, pantalla de carga, botones accesibles
├── assets/
│   ├── sprites/
│   ├── models_3d/              # Modelos .glb/.gltf low-poly estilizados y materiales del tablero 2.5D
│   ├── audio/                  # music/, sfx/, voices/
│   ├── fonts/
│   └── videos/
└── tests/                      # Pruebas unitarias / smoke (modelos, motor adaptativo, persistencia)
```

### 3.2 Registro cerrado de Autoloads (máximo 7, <250 líneas c/u)

| # | Nombre | Archivo | Única responsabilidad | Prohibido hacer aquí |
|---|---|---|---|---|
| 1 | `AppConfig` | `res://core/autoloads/app_config.gd` | Leer configuración local (`.env` en dev, valores por defecto seguros en build) y banderas de plataforma (`steam`, `offline`, `teacher_mode`). | Guardar API keys reales o contraseñas; hacer peticiones de negocio. |
| 2 | `SessionManager` | `res://core/autoloads/session_manager.gd` | Perfil activo (ID local/Steam o cuenta de Modo Aula), rol (`student`/`teacher`), selección de unidad/modo y reseteo limpio al cerrar sesión. | Almacenar catálogos de imágenes o bancos enteros de preguntas. |
| 3 | `ContentRepository` | `res://core/autoloads/content_repository.gd` | Cargar y validar `data/curriculum/bands.json` y bancos por banda, filtrar por `level_band`, `topic_id`, `difficulty`, `question_type` y exponer `get_questions(filter)`. | Mezclar lógica de UI o modificar progreso del jugador. |
| 4 | `AdaptiveEngine` | `res://core/autoloads/adaptive_engine.gd` | Evaluar `AttemptRecord` para ajustar dificultad (`0..2`) con reglas anti-frustración y delegar diagnóstico global a `DiagnosticEngine`. | Hablar con HTTP o depender de una asignatura concreta. |
| 5 | `PersistenceService` | `res://core/autoloads/persistence_service.gd` | Guardar/cargar progreso en JSON versionado con escritura atómica y respaldo `.bak`, unión monotónica de álbum/logros y puente opcional a Steam Cloud o Supabase. | Bloquear la partida esperando respuesta de red. |
| 6 | `AudioManager` | `res://core/autoloads/audio_manager.gd` | Crear/controlar buses (`Master`, `Music`, `Voice`, `SFX`), guardar volúmenes en `ConfigFile`, música global sin reinicio y banco de elogios/ánimos. | Invocar APIs de TTS externas con claves embebidas. |
| 7 | `SceneRouter` | `res://core/autoloads/scene_router.gd` | Gestionar cambios de escena directos o con `PantallaCarga` (`ResourceLoader.load_threaded_request`) y pila de retorno limpia. | Contener lógica de tablero, minijuegos o autenticación. |

---

## 4. Contratos de Datos y Código (Invariantes Anti-Inconsistencia)

### 4.1 Contrato `QuestionData` (Esquema JSON v1 agnóstico a la asignatura)

Todo archivo bajo `res://data/curriculum/` contiene un arreglo de objetos con esta estructura exacta (sin alias alternativos):

```json
{
  "id": "math_b4_mul_001",
  "subject": "matematicas",
  "level_band": "band_4",
  "topic_id": "multiplicacion",
  "difficulty": 1,
  "question_type": "multiple_choice",
  "prompt": "14 × 6",
  "correct_answer": "84",
  "distractors": ["74", "86", "94"],
  "hint": "Descompón 14 en 10 + 4 y multiplica cada parte por 6.",
  "explanation": "(10 × 6) + (4 × 6) = 60 + 24 = 84.",
  "media_ref": "",
  "metadata": {
    "skill": "mental_arithmetic",
    "grade_equiv": 4
  }
}
```

**Valores permitidos:**
- `level_band`: identificador declarado en `res://data/curriculum/bands.json` (ej. `"band_1"`, `"band_2"`, `"band_4"`, `"band_pro"`). Así el juego escala de nivel inicial a avanzado sin tocar código.
- `difficulty`: `0` (Fácil), `1` (Media), `2` (Difícil) **dentro de la banda activa**.
- `question_type`: `"multiple_choice"`, `"match_pairs"`, `"classify"`, `"sequence"`, `"true_false"`, `"step_by_step"`.
- `media_ref`: ruta relativa `res://assets/...` opcional (vacía si no aplica).
- `metadata`: diccionario opcional para parámetros propios de un tipo de pregunta (por ejemplo, `category_bins` en `classify`, `pairs` en `match_pairs` o `steps` en `step_by_step`).

#### 4.1.1 Aislamiento por banda (`bands.json`) y prueba diagnóstica de prerrequisitos

Cada banda vive aislada en su propia carpeta (`res://data/curriculum/bands/<band_id>/questions.json`) y se declara en `res://data/curriculum/bands.json`:

```json
{
  "bands": [
    {
      "band_id": "band_1",
      "display_name": "Nivel 1 — Fundamentos",
      "grade_equiv": 1,
      "question_file": "res://data/curriculum/bands/band_1/questions.json",
      "prerequisite_band": "",
      "adaptive_thresholds": {
        "fast_threshold_sec": 7.0,
        "slow_threshold_sec": 15.0,
        "max_consecutive_errors": 2
      },
      "topics": [
        { "topic_id": "suma", "label": "Suma", "prerequisites": [] },
        { "topic_id": "resta", "label": "Resta", "prerequisites": ["suma"] }
      ]
    },
    {
      "band_id": "band_4",
      "display_name": "Nivel 4 — Dominio Completo",
      "grade_equiv": 4,
      "question_file": "res://data/curriculum/bands/band_4/questions.json",
      "prerequisite_band": "",
      "adaptive_thresholds": {
        "fast_threshold_sec": 5.0,
        "slow_threshold_sec": 11.0,
        "max_consecutive_errors": 2
      },
      "topics": [
        { "topic_id": "suma", "label": "Suma", "prerequisites": [] },
        { "topic_id": "resta", "label": "Resta", "prerequisites": ["suma"] },
        { "topic_id": "multiplicacion", "label": "Multiplicación", "prerequisites": ["suma", "resta"] },
        { "topic_id": "division", "label": "División", "prerequisites": ["suma", "resta", "multiplicacion"] }
      ]
    }
  ]
}
```

**Invariantes obligatorias:**
1. **Aislamiento estricto:** `ContentRepository` solo carga al pool activo el archivo de la banda seleccionada, garantizando que **nunca se mezclen dificultades de otro grado**.
2. **Submodos de práctica:** `solo` (únicamente el `topic_id` elegido) o `acumulativo` (el tema elegido más sus prerrequisitos dentro de la misma banda).
3. **Prueba Diagnóstica de Prerrequisitos (`PrerequisiteValidator` en `core/services/`):** al elegir un tema cuyos `prerequisites` aún no hayan sido validados en esa banda, presenta **1 pregunta sencilla (`difficulty == 0`, estrictamente de la banda activa)** por cada prerrequisito en orden. Si aprueba todas, registra el desbloqueo en `PersistenceService` y entra al tablero; si falla, muestra la respuesta correcta, pista, audio de ánimo y dos acciones: **"Repasar [tema fallado]"** (redirige a ese tema en modo `solo`) o **"Reintentar"**.
4. **Sin emojis crudos ni voz online obligatoria:** la interfaz usa iconos propios y las locuciones del nuevo tutor se empaquetan localmente en `res://assets/audio/voices/` (100% offline; declarar audio pre-generado por IA en Steamworks si se usa ElevenLabs u otro sintetizador).
5. **Sincronización sin discrepancias en multijugador online:** todos los clientes reciben los bancos JSON vía actualizaciones gratuitas de SteamPipe y validan al unirse al Lobby la huella criptográfica corta `curriculum_fingerprint` (SHA-256 de `bands.json` + bancos de banda). En cada ronda el **Host tiene autoridad**: elige/genera las preguntas usando `match_seed` determinístico (`QuestionGenerator` / `ContentRepository.get_deterministic_round`) o envía el payload ligero (~1 KB) a los rivales, asegurando idénticas preguntas y orden. En modo asimétrico (ej. adulto `band_4` vs niño `band_1`), cada jugador recibe una semilla determinística para su propia banda.

### 4.2 Contrato `MinigameBase`, `MinigameContext` y `MinigameResult`

Todo minijuego debe residir en su carpeta dentro de `res://features/minigames/<id>/`, tener como raíz un nodo `Control` y heredar de `MinigameBase`:

```gdscript
class_name MinigameContext
extends RefCounted

var minigame_id: String = ""
var level_band: String = "band_1"
var topic_ids: Array[String] = []
var difficulty: int = 0
var target_hits: int = 3
var max_lives: int = 3
var questions: Array[QuestionData] = []
var theme_id: String = "default"
var match_seed: int = 0
var player_id: String = "default"
```

```gdscript
class_name AttemptRecord
extends RefCounted

var topic_id: String = ""
var question_id: String = ""
var difficulty: int = 0
var is_correct: bool = false
var response_time_sec: float = 0.0
var minigame_id: String = ""
var timestamp_unix: int = 0
```

```gdscript
class_name MinigameResult
extends RefCounted

var minigame_id: String = ""
var won: bool = false
var hits: int = 0
var mistakes: int = 0
var elapsed_sec: float = 0.0
var attempts: Array[AttemptRecord] = []
var match_seed: int = 0
var player_id: String = "default"
```

```gdscript
class_name MinigameBase
extends Control

signal minigame_finished(result: MinigameResult)

var _context: MinigameContext

func setup(context: MinigameContext) -> void:
	_context = context
	_on_setup(context)

func start_minigame() -> void:
	visible = true
	_on_start()

func _on_setup(_context: MinigameContext) -> void:
	push_error("Implementar _on_setup() en el minijuego hijo.")

func _on_start() -> void:
	push_error("Implementar _on_start() en el minijuego hijo.")

func _finish_minigame(result: MinigameResult) -> void:
	visible = false
	minigame_finished.emit(result)
```

**Prohibiciones estrictas dentro de un minijuego:**
- No alterar la casilla actual ni el estado del tablero.
- No sumar monedas ni desbloquear logros directamente.
- No leer ni escribir archivos en `user://` ni hacer llamadas HTTP.
- El controlador del **Tablero** recibe `MinigameResult` y centraliza recompensas, `AdaptiveEngine`, `PersistenceService` y registro de historial.

### 4.3 Contrato `BoardDefinition` (Tablero Data-Driven)

En lugar de diccionarios hardcodeados en `tablero.gd`, cada tablero se define en `res://data/boards/<board_id>.json`:

```json
{
  "board_id": "mundo_01",
  "title": "Ruta Principal",
  "total_tiles": 29,
  "branch_tile": 12,
  "shortcut_total_tiles": 24,
  "main_path": [
    { "index": 1, "ratio": 0.039, "tile_type": "minigame", "minigame_pool": ["arcade_targets"] },
    { "index": 12, "ratio": 0.426, "tile_type": "branch", "minigame_pool": ["cockpit_choice"] },
    { "index": 29, "ratio": 1.000, "tile_type": "final_exam", "minigame_pool": [] }
  ],
  "shortcut_path": [
    { "index": 12, "ratio": 0.000, "tile_type": "branch", "minigame_pool": ["cockpit_choice"] },
    { "index": 24, "ratio": 1.000, "tile_type": "final_exam", "minigame_pool": [] }
  ],
  "fallback_rules": {
    "requires_topic_for_lab": ""
  }
}
```

### 4.4 Contratos `CollectibleCatalog` y `AchievementCatalog`

- **`res://data/collectibles/catalog.json`:** Guarda `id: int`, `group_id: String`, `group_title: String`, `name: String`, `rarity: String`, `texture_path: String`. La escena del álbum hace `load(entry.texture_path)` **solo** para los ítems visibles en la página actual y suelta referencias al salir de la página.
- **`res://data/achievements/catalog.json`:** Guarda `id: int`, `code: String`, `title: String`, `description: String`, `icon_path: String`, `steam_api_name: String`. El mismo ID local mapea 1:1 con el logro en Steamworks.

### 4.5 Contrato `AdaptiveEngine` y `DiagnosticEngine`

Parámetros configurables por cada `level_band` en `res://data/curriculum/bands.json` (no fijos en código):
- `fast_threshold_sec: float = 5.0` (respuesta correcta rápida → promueve dificultad hasta `2`).
- `slow_threshold_sec: float = 11.0` (demora excesiva → reduce dificultad en 1 nivel para prevenir frustración, incluso si acierta).
- `max_consecutive_errors: int = 2` (en dificultad `1`, 2 errores seguidos bajan a `0`; en dificultad `2`, 1 error baja a `1`).

`DiagnosticEngine.analyze(attempts: Array[AttemptRecord], topic_labels: Dictionary) -> Dictionary` devuelve:
`{ "title", "level", "diagnosis", "recommendation", "weak_topics": Array[String], "per_topic": Dictionary }`.
No debe mencionar nombres de asignaturas ni minijuegos concretos en duro; usa `topic_labels`.

### 4.6 Contrato de Persistencia y Seguridad

- **Archivo local:** `user://saves/<profile_id>.json` con `"schema_version": 1`.
- **Escritura atómica:** Escribir a `.tmp`, validar cierre, rotar el anterior a `.bak` y renombrar `.tmp` → `.json`.
- **Unión monotónica:** Las colecciones (`collectibles_owned`) y logros (`achievements_owned`) siempre se combinan por unión matemática ordenada (nunca se sobrescriben con una lista más corta).
- **Si se activa Modo Aula opcional (Supabase / PostgreSQL):**
  - Autenticación real (Supabase Auth o RPC con hash seguro); **nunca** consultar contraseñas en texto plano en la URL.
  - Políticas **RLS** habilitadas en todas las tablas.
  - Cualquier integración con modelos de IA o TTS en producción pasa por un backend proxy (nunca expone claves en el ejecutable del juego).

---

## 5. Hoja de Ruta Secuencial Obligatoria (Fases 0 a 9)

No inicies una fase hasta cumplir los criterios de aceptación (*Done*) de la anterior.

### Fase 0 — Identidad, Diseño y Setup Limpio
- **Objetivo:** Cerrar la ficha de identidad de la Sección 0.2 y crear el esqueleto vacío del proyecto en la versión estable actual de Godot 4.x.
- **Archivos clave:** `project.godot`, `.gitignore`, `.env.example`, carpetas vacías de la Sección 3.1, `ESTADO_PROYECTO.md` actualizado.
- **Criterio de aceptación:** Identidad y asignatura definidas; `project.godot` abre sin errores en la versión estable actual de Godot 4.x; primer commit Git limpio; cero secretos y cero archivos copiados de otros proyectos.

### Fase 1 — Núcleo Arquitectónico y Navegación
- **Objetivo:** Implementar modelos tipados, los 7 autoloads oficiales, el `Theme` global y la `PantallaCarga` asíncrona.
- **Archivos clave:** `core/models/*.gd`, `core/autoloads/*.gd`, `core/services/*.gd`, `ui/theme/`, `ui/components/loading_screen.tscn`.
- **Criterio de aceptación:** El proyecto arranca sin errores en consola, cambia de escena con carga asíncrona, guarda y lee volúmenes de audio y pasa una prueba rápida (*smoke test*) offline.

### Fase 2 — Currículo v1 y Motor Adaptativo
- **Objetivo:** Crear el primer banco curricular original y validar las reglas pedagógicas sin depender de la UI.
- **Archivos clave:** `data/curriculum/*.json` (mínimo 40–60 preguntas originales equilibradas entre `difficulty` 0, 1 y 2 y múltiples `topic_id`), `tests/test_adaptive_engine.gd`, `tests/test_content_repository.gd`.
- **Criterio de aceptación:** Validador JSON pasa al 100% sin IDs duplicados ni distractores iguales a la respuesta correcta; pruebas de `AdaptiveEngine` verifican aceleración, consolidación y anti-frustración.

### Fase 3 — Menú Principal, Perfiles, Ajustes y Selector de Bandas/Temas
- **Objetivo:** Construir el punto de entrada amigable para todo público.
- **Archivos clave:** `features/menu/*`, `core/services/prerequisite_validator.gd`.
- **Criterio de aceptación:** Se puede jugar inmediatamente en perfil local (sin login), cambiar volumen de los 4 buses, elegir resolución/pantalla completa, seleccionar **banda (`level_band`) + tema + submodo (`solo`/`acumulativo`) + prueba diagnóstica de prerrequisitos**, y todo funciona sin internet y con `MOUSE_FILTER_IGNORE` en textos de botones.

### Fase 4 — Tablero Interactivo 2.5D Data-Driven y Examen Final
- **Objetivo:** Construir el bucle central del juego leyendo `BoardDefinition` (Mundo 1: Valle Prehistórico / Dinosaurios en diorama 3D estilizado + HUD 2D), estructurado sobre una lista `players: Array` (1 a 4 fichas; 1 jugador = `players.size() == 1`) para habilitar el Modo Fiesta sin reescribir el tablero.
- **Archivos clave:** `data/boards/world_01_dino_valley.json`, `features/board/*`.
- **Criterio de aceptación:** Dado 3D animado/físico con audio, avance sobre `Path3D` (`PathFollow3D`), cámara suave siguiendo la ficha, bifurcación obligatoria con atajo, tutorial guiado de primera visita persistido por perfil, Examen Final de 5 preguntas en interfaz 2D nítida con **resumen visual real de aciertos/errores** y reanudación fiel tras cerrar/abrir el juego.

### Fase 5 — Framework `MinigameBase` y los 7 Minijuegos
- **Objetivo:** Implementar la base compartida y construir **un minijuego a la vez** sobre el mismo contrato.
- **Archivos clave:** `features/minigames/_base/*` + las 7 carpetas (`arcade_targets`, `balance_scale`, `circuit_match`, `conveyor_sort`, `explorer_hunt`, `lab_builder`, `cockpit_choice`).
- **Criterio de aceptación (por cada minijuego):** Hereda de `MinigameBase`, usa `MinigameHUD` y `Scratchpad` si aplica, recibe `QuestionData` exclusivamente desde `MinigameContext`, funciona de forma aislada y dentro del tablero, nunca queda bloqueado ante falta de red y emite `MinigameResult` completo.

### Fase 6 — Metajuego: Monedas, Álbum Lazy-Loaded y Logros
- **Objetivo:** Completar el ciclo de recompensa y motivación a largo plazo.
- **Archivos clave:** `data/collectibles/catalog.json`, `data/achievements/catalog.json`, `features/album/*`, `features/achievements/*`.
- **Criterio de aceptación:** El álbum carga texturas solo de la página visible, permite comprar sobres con monedas ganadas en el juego, evita duplicados/encogimiento al guardar, muestra notificaciones de logro y los IDs coinciden con la tabla de Steamworks.

### Fase 7 — Módulos Pedagógicos Avanzados
- **Objetivo:** Completar herramientas de apoyo y análisis docente.
- **Archivos clave:** `features/teacher_panel/*`, `features/tutorials/*`, `features/tutor_ai/*`.
- **Criterio de aceptación:** El Panel Docente muestra KPIs, gráficos y diagnóstico dinámico según los `topic_id` reales del currículo; los tutoriales funcionan sin red; el sistema de pistas ofrece explicaciones locales determinísticas (`hint` y `explanation`) y deja listo el conector opcional para un proxy IA externo.

### Fase 8 — Pulido, Pruebas End-to-End y Exportación PC (+ Web opcional)
- **Objetivo:** Cerrar calidad de producto y automatizar builds reproducibles.
- **Archivos clave:** `export_presets.cfg`, pruebas E2E en `tests/`, checklist de accesibilidad, opcional `.github/workflows/deploy.yml` con nombres de archivo exactos sensibles a mayúsculas.
- **Criterio de aceptación:** Partida completa superable offline de inicio a fin (incluyendo atajo, examen aprobado/reprobado, tienda, logros y cierre/reapertura), cero errores en consola, compilación limpia para Windows (y Linux/Web si aplica).

### Fase 8B — Modo Fiesta Multijugador (Local 2–4 jugadores + Online Steam Lobbies)
- **Objetivo:** Agregar competencia estilo *Mario Party* aprovechando los contratos `match_seed`, `player_id` y la lista `players[]` del tablero 2.5D.
- **Alcance:**
  - **Local (1 PC + *Steam Remote Play Together*):** 2 a 4 fichas por turnos en el tablero y competencia de velocidad/precisión en minijuegos (podio con monedas extra). Permite juego asimétrico justo (ej. adulto en `band_4` vs niño en `band_1`).
  - **Online P2P gratuito con GodotSteam:** *Steam Lobbies* + *Steam Networking Sockets* (relay gratuito de Valve sin servidores dedicados), verificación obligatoria de `curriculum_fingerprint` al entrar a la sala y rondas autoritativas dictadas por el Host con `match_seed`.
- **Criterio de aceptación:** Dos jugadores (local u online en entorno de prueba Steam) ven exactamente las mismas preguntas en el mismo orden, comparan tiempos de resolución y actualizan el podio sin desincronización.

### Fase 9 — Publicación Comercial en Steam (Checklist)
1. **Integración técnica opcional con Steamworks:** Integrar **GodotSteam** para logros (`steam_api_name` desde `catalog.json`), Steam Cloud (respaldando `user://saves/`) y Steam Overlay. Mantener `steam_appid.txt` solo en entorno de desarrollo.
2. **Cuenta y contratos:** Crear cuenta de **Steamworks Partner** (`partner.steamgames.com`) como **Individual / Sole Proprietor** (persona natural, sin necesitar empresa), usando tu **nombre legal exacto** (no seudónimo ni nombre de estudio en el campo legal; el nombre del estudio se configura después en la página de tienda), cargo `Owner`, firma digital del **NDA** y del **Steam Distribution Agreement**.
3. **Tarifa Steam Direct:** Pagar **$100 USD por juego** a través del checkout normal de la tienda de Steam (tarjeta internacional o método aceptado en tu región; **no** se puede pagar con saldo de Steam Wallet; solo usuarios Admin de Steamworks). Genera un *App Credit* ligado a tu cuenta Admin. Valve la **reembolsa/recupera** en tu liquidación mensual cuando el juego supera **$1,000 USD en ingresos brutos ajustados**.
4. **Verificaciones posteriores al pago (especialmente desde Venezuela):**
   - **Verificación de identidad (KYC):** Subir documento oficial de identidad (y posiblemente una selfie en vivo). Para Venezuela se recomienda fuertemente el **pasaporte vigente** por sus estándares internacionales MRZ; la cédula suele generar más trabas en la validación automática.
   - **Entrevista fiscal digital (Formulario W-8BEN):** Es un cuestionario web automatizado (no una llamada ni videollamada) que genera tu formulario **W-8BEN** (persona natural fuera de EE. UU.) o **W-8BEN-E** (empresa). Ingresa tu **RIF personal** como *Foreign TIN* (identificador fiscal extranjero), no la cédula sola. Sin tratado vigente aplicable, la retención sobre ventas en EE. UU. puede ser hasta del 30%.
   - **Cuenta bancaria:** Configurar una cuenta capaz de recibir **transferencias internacionales SWIFT en USD**. El nombre legal del titular de la cuenta bancaria **debe coincidir exactamente letra por letra** con tu nombre legal en Steamworks, documento de identidad y RIF (sin alias ni abreviaciones). Los pagos se emiten al superar **$100 USD** acumulados (~30 días tras cerrar el mes).
   - La verificación de identidad, fiscal y bancaria puede tardar **hasta 30 días**; complétala con anticipación.
5. **Página de tienda y cumplimiento:**
   - Activos de cápsula (header, main, small, vertical, library hero/logo), mínimo 5 capturas y al menos **1 tráiler con gameplay real**.
   - Encuesta de contenido y clasificaciones por edad (requeridas en regiones como Alemania).
   - **Declaración obligatoria de contenido generado por IA** si se utilizó IA generativa para arte, audio, texto o código.
6. **Subida de build vía SteamPipe:**
   - Subir el ejecutable compilado para Windows (y Linux si aplica), configurar depots y launch options.
   - Ejecutar y probar el juego **lanzado directamente desde el cliente de Steam al menos 5 minutos** antes de enviarlo a revisión.
7. **Revisiones y plazos obligatorios:**
   - **Revisión de página de tienda** y **revisión de build**: Valve estima 3–5 días hábiles cada una; planifica **7+ días hábiles** por revisión.
   - **Espera mínima de 21 días** desde el pago de Steam Direct hasta el lanzamiento en tu primer título.
   - Página pública en estado **"Próximamente" (*Coming Soon*) al menos 2 semanas** antes de lanzar.
   - El lanzamiento no es automático: debes presionar manualmente el botón **"Release App"** una vez aprobadas todas las verificaciones.

---

## 6. Protocolo Anti-Inconsistencia para la IA

### 6.1 Flujo obligatorio en cada sesión o actualización
1. **Leer:** `AGENTS.md`, `ESTADO_PROYECTO.md` y la sección relevante de `RECETA_DESARROLLO.md`.
2. **Verificar límite:** Confirmar a qué fase pertenece la tarea y qué contratos toca (`QuestionData`, `MinigameBase`, `BoardDefinition`, etc.).
3. **Proponer antes de romper contratos:** Si un cambio requiere un autoload nuevo, un campo nuevo en `QuestionData` o mover carpetas, redactar y aprobar primero un **ADR** en `ESTADO_PROYECTO.md`.
4. **Implementar y probar:** Escribir código tipado dentro del alcance exacto de la tarea; validar arranque limpio y modo offline.
5. **Registrar:** Actualizar checklists y estado de componentes en `ESTADO_PROYECTO.md` antes de cerrar la respuesta.

### 6.2 Señales de alerta (rechazar o corregir de inmediato)
- Crear scripts fuera del árbol oficial o dejar escenas duplicadas (`Tablero_v1`, `Tablero_nuevo`, `backup.tscn`).
- Agregar un 8.º autoload sin ADR.
- Duplicar un banco de preguntas dentro de un minijuego con llaves distintas a `QuestionData`.
- Hardcodear API keys, tokens, contraseñas o rutas locales absolutas (`C:\Users\...`).
- Modificar `monedas`, `casilla_actual` o `user://` desde dentro de un minijuego.
- Precargar docenas de imágenes del álbum al iniciar el juego.
- Mezclar emojis Unicode sin soporte o dejar etiquetas de botones sin `MOUSE_FILTER_IGNORE`.

### 6.3 Plantilla de prompt para pedir nuevas actualizaciones a la IA

Copia y pega este bloque al iniciar cualquier tarea en el futuro:

```text
Lee primero AGENTS.md, ESTADO_PROYECTO.md y RECETA_DESARROLLO.md.
Estamos trabajando en la Fase [N].
Objetivo de esta tarea: [Describe el cambio concreto].

Restricciones obligatorias:
- Respeta la estructura de carpetas, los 7 autoloads y los contratos (QuestionData, MinigameBase, BoardDefinition).
- No copies nada de El_Camino_Matematico ni agregues claves/secretos en el código.
- Todo debe seguir funcionando offline en PC (Steam).
- Al terminar, dime qué archivos creaste/editaste, cómo validaste la tarea y actualiza ESTADO_PROYECTO.md.
```
