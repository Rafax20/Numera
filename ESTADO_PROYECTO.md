# Estado del Proyecto — Numera

> Archivo vivo. Debe actualizarse al cerrar cada tarea, hito o cambio de arquitectura.
> Referencia maestra: [RECETA_DESARROLLO.md](RECETA_DESARROLLO.md) | Reglas para IA: [AGENTS.md](AGENTS.md)

## Estado actual
- **Fase activa:** `Proyecto listo para lanzamiento externo en Steam (Fases 0-9 tecnicas completadas)`
- **Estado general:** Fases 0, 1, 2, 3, 4, 5, 6, 7, 8, 8B y preparacion tecnica de Fase 9 completadas y verificadas en Godot 4.8-stable headless CLI (`71 PASS, 0 FAIL`, 30/30 escenas `.tscn` limpias, 0 fugas de RIDs). Solo restan los tramites externos del autor en Steamworks Partner (descarga de plantillas Desktop, pago $100 USD, KYC pasaporte, W-8BEN con RIF, SWIFT USD, capsulas y `Release App`).
- **Última actualización:** 2026-12-22
- **Versión activa de Godot:** Godot 4.8-stable (rama Godot 4.x estable, actualizable de forma continua según ADR-003)

---

## Ficha de Identidad (Fase 0)

| Campo | Valor |
|---|---|
| Nombre comercial | **Numera** (confirmado) |
| Asignatura principal | **Matemáticas** (cálculo mental, operaciones, fracciones, proporcionalidad y lógica) |
| Público objetivo | **Todas las edades y niveles escalables** (sin etiqueta de "primaria"; bandas `level_band` aisladas) |
| Mundo 1 / Ambientación | **Dinosaurios / Valle Prehistórico** (arquitectura multi-mundo, 100% original) |
| Dirección visual | **2.5D Híbrido — Aventura ilustrada colorida para todas las edades** (confirmado: diorama 3D estilizado en tablero + dado 3D + UI y minijuegos 2D súper claros) |
| Mascota / Tutor guía | **Mia** (tutora virtual original con nueva voz pregrabada offline en `assets/audio/voices/`) |
| Temática del álbum coleccionable | **Dinosaurios y fósiles originales** (confirmado, *lazy-loaded*, cero marcas de terceros) |
| Plataformas objetivo | Steam (Windows / Linux) + opcional Web / Itch.io |

---

## Checklist Maestro de Fases

- [x] **Fase 0 — Identidad, Diseño y Setup Limpio** *(Completada: ficha cerrada con `Numera`, `Mia`, álbum de dinosaurios y fósiles, 2.5D Híbrido, esqueleto Godot 4.x y primer commit limpio)*
- [x] **Fase 1 — Núcleo Arquitectónico y Navegación** *(Completada y verificada por CLI headless en Godot 4.8-stable: 0 errores de arranque y smoke tests PASS)*
- [x] **Fase 2 — Currículo v1 y Motor Adaptativo** *(Completada y verificada por CLI headless en Godot 4.8-stable: 102 preguntas originales exactas en `band_1`/`band_4`, `QuestionGenerator` determinístico, huella SHA-256 y `33 PASS, 0 FAIL`)*
- [x] **Fase 3 — Menú Principal, Perfiles, Ajustes y Selector de Bandas/Temas** *(Completada y verificada por CLI headless en Godot 4.8-stable: `main_menu.tscn`, modales de perfil/ajustes/selector con diagnóstico, `board_placeholder.tscn` y `37 PASS, 0 FAIL`)*
- [x] **Fase 4 — Tablero Interactivo 2.5D Data-Driven y Examen Final** *(Completada y verificada por CLI headless en Godot 4.8-stable: `world_01_dino_valley.json`, `board_25d.tscn`, `dice_3d.tscn`, `challenge_panel.tscn`, `exam_summary_modal.tscn`, `board_tutorial_overlay.tscn`, `BoardLogicService`, `BoardPlayerState` y `44 PASS, 0 FAIL`)*
- [x] **Fase 5 — Framework `MinigameBase` y los 7 Minijuegos** *(Completada y verificada por CLI headless en Godot 4.8-stable: `MinigameBase`, `MinigameHUD`, `InstructionBanner`, `Scratchpad`, `MinigameRegistry`, los 7 minijuegos integrados en `Board25D` y `49 PASS, 0 FAIL`)*
- [x] **Fase 6 — Metajuego: Monedas, Álbum Lazy-Loaded y Logros** *(Completada y verificada por CLI headless en Godot 4.8-stable: 24 laminas y 8 medallones SVG originales, `MetagameCatalogService`, `PackShopService`, `AchievementService`, `album_scene.tscn` con lazy loading real y `56 PASS, 0 FAIL`)*
- [x] **Fase 7 — Módulos Pedagógicos Avanzados** *(Completada y verificada por CLI headless en Godot 4.8-stable: `AnalyticsService` + export CSV, `TeacherPanel` con `TopicChart` dinamico, `TutorialCatalogService` + `tutorials_scene.tscn`, `TutorService` + `tutor_assistant_modal.tscn` y `60 PASS, 0 FAIL`)*
- [x] **Fase 8 — Pulido, Pruebas End-to-End y Exportación PC (+ Web opcional)** *(Completada y verificada por CLI headless en Godot 4.8-stable: 6 SFX WAV originales, pulido teclado, `CHECKLIST_ACCESIBILIDAD_QA.md`, `export_presets.cfg` Win/Linux/Web, CI workflow, suite E2E y `64 PASS, 0 FAIL`)*
- [x] **Fase 8B — Modo Fiesta Multijugador (Local 2-4 jugadores + Online Steam Lobbies)** *(Completada y verificada por CLI headless en Godot 4.8-stable: `PartyMatchService`, `SteamLobbyAdapter` autoritativo por Host con huella SHA-256, `party_lobby_modal.tscn`, `party_podium_modal.tscn`, turnos 2-4 en `Board25D` y `68 PASS, 0 FAIL`)*
- [x] **Fase 9 — Publicación Comercial en Steam (Integracion tecnica y Kit SteamPipe)** *(Preparacion tecnica completada y verificada por CLI headless en Godot 4.8-stable: `SteamworksAdapter` offline-safe, ganchos en `AppConfig`/`PersistenceService`, plantillas `.vdf`, `achievements_steamworks.json`, `store_copy_es_en.md`, `GUIA_PUBLICACION_STEAM.md` y `71 PASS, 0 FAIL`. Pendientes unicamente los tramites externos del autor en Steamworks Partner)*

---

## Registro Oficial de Autoloads (Máximo 7)

| # | Autoload | Ruta | Estado |
|---|---|---|---|
| 1 | `AppConfig` | `res://core/autoloads/app_config.gd` | Implementado |
| 2 | `SessionManager` | `res://core/autoloads/session_manager.gd` | Implementado |
| 3 | `ContentRepository` | `res://core/autoloads/content_repository.gd` | Implementado |
| 4 | `AdaptiveEngine` | `res://core/autoloads/adaptive_engine.gd` | Implementado |
| 5 | `PersistenceService` | `res://core/autoloads/persistence_service.gd` | Implementado |
| 6 | `AudioManager` | `res://core/autoloads/audio_manager.gd` | Implementado |
| 7 | `SceneRouter` | `res://core/autoloads/scene_router.gd` | Implementado |

---

## Registro Oficial de Minijuegos

| ID | Arquetipo / Mecánica base | Adaptación a la asignatura elegida | Estado |
|---|---|---|---|
| `arcade_targets` | Seleccionar / impactar el objetivo correcto en movimiento | Seleccionar el resultado correcto entre objetivos móviles | Implementado |
| `balance_scale` | Equilibrar o elegir el valor/concepto equivalente | Equilibrar la balanza eligiendo el valor o expresión equivalente | Implementado |
| `circuit_match` | Conectar pares relacionados (pregunta ↔ respuesta) | Conectar pares de expresiones matemáticas ↔ resultados correctos | Implementado |
| `conveyor_sort` | Clasificar elementos en categorías antes del límite | Clasificar operaciones/números por resultado o propiedad antes del límite | Implementado |
| `explorer_hunt` | Exploración interactiva y resolución guiada por pasos | Explorar el escenario resolviendo retos numéricos paso a paso con pizarra | Implementado |
| `lab_builder` | Construcción / secuencia / procedimiento paso a paso | Resolver problemas de proporcionalidad, regla de tres o secuencias por etapas | Implementado |
| `cockpit_choice` | Decisión rápida de bifurcación (desbloquea el atajo) | Elegir la compuerta con el cálculo correcto para desbloquear el atajo | Implementado |

---

## Registro de Decisiones de Arquitectura (ADR)

### ADR-001 — Política *Clean-Room* e independencia intelectual
- **Fecha:** 2026-12-21
- **Estado:** Aprobado
- **Contexto:** El proyecto previo `El_Camino_Matematico` fue entregado como defensa de tesis en URBE, por lo que no se desea depender ni entrar en conflicto de derechos sobre su código, arte o marca al publicar comercialmente un nuevo juego.
- **Decisión:** `Nuevo_Juego` se construye desde cero en un repositorio independiente. Se toman únicamente los conceptos y mecánicas generales de diseño didáctico como inspiración; todo el código, los activos visuales/sonoros, la mascota, el título, la colección de láminas y el contenido curricular serán 100% originales y libres de marcas de terceros.

### ADR-002 — Enfoque *Offline-First* para Steam y Godot 4.x estable (`GL Compatibility`)
- **Fecha:** 2026-12-21
- **Estado:** Aprobado
- **Contexto:** El nuevo juego apunta a publicación comercial en Steam (PC) con posibilidad futura de compilación Web/Itch.io o Modo Aula conectado.
- **Decisión:** Se adopta Godot 4.x estable con renderer `GL Compatibility`, resolución base `1280x720` y persistencia local atómica como fuente primaria (cero dependencia de login o servidores externos para jugar). Steamworks (GodotSteam), Supabase (Modo Aula) y Tutor IA se integrarán únicamente como adaptadores opcionales y sin secretos en el repositorio.

### ADR-003 — Política de actualización continua de Godot 4.x
- **Fecha:** 2026-12-21
- **Estado:** Aprobado
- **Contexto:** El autor desea aprovechar mejoras continuas de Godot sin quedar congelado en una subversión específica.
- **Decisión:** El proyecto adopta una política *rolling* dentro de **Godot 4.x estable**. Toda actualización de subversión exige rama de respaldo en Git, verificación de compatibilidad de addons (como GodotSteam), prueba de humo offline y actualización del registro de versión en `ESTADO_PROYECTO.md`.

### ADR-004 — Enfoque pedagógico combinado: Historia e Inglés (CLIL)
- **Fecha:** 2026-12-21
- **Estado:** Reemplazado por ADR-005
- **Contexto:** Propuesta inicial de diferenciación respecto a `El_Camino_Matematico`.
- **Decisión:** Se evaluó Historia e Inglés (CLIL), posteriormente reemplazada a solicitud del autor por Matemáticas universales y escalables por niveles.

### ADR-005 — Matemáticas para todas las edades y escalabilidad por bandas (`level_band`)
- **Fecha:** 2026-12-21
- **Estado:** Aprobado
- **Contexto:** El autor domina el diseño didáctico en Matemáticas, desea evitar etiquetas como "primaria" para que jóvenes y adultos puedan jugar sin presión, y quiere que el juego sea escalable para cubrir progresivamente distintos niveles/grados (ej. desde nivel inicial equivalente a 1.º grado hasta niveles avanzados).
- **Decisión:** Se establece **Matemáticas** (`"subject": "matematicas"`) con progresión desacoplada en dos ejes: **`level_band`** (banda/etapa elegida por el jugador, mapeable internamente a grados escolares en `data/curriculum/bands.json` sin mostrar etiquetas infantiles en UI) y **`difficulty`** (`0..2` dentro de cada banda, ajustada dinámicamente por `AdaptiveEngine` con umbrales de tiempo por banda). Se mantiene estricta política *clean-room* (código, arte, título, ambientación, colección y banco de retos 100% nuevos).

### ADR-006 — Identidad oficial `Numera`, Mundo 1 Dinosaurios y dirección de arte universal
- **Fecha:** 2026-12-21
- **Estado:** Aprobado
- **Contexto:** Se requiere una marca propia universal ES/EN, un universo visual distinto al tema espacial de la tesis y un estilo colorido que no resulte infantilizante para jugadores mayores.
- **Decisión:** El título oficial es **Numera**. El primer tablero (`world_01_dino_valley.json`) usa una temática original de **Dinosaurios / Valle Prehistórico** (sin marcas de terceros) sobre arquitectura multi-mundo, con estilo **aventura ilustrada 2D colorida para todas las edades** (paleta cálida natural + UI limpia) y un nuevo tutor con voz pregrabada local offline (audio IA pre-generado se declarará en Steamworks).

### ADR-007 — Aislamiento estricto de bancos por banda y `PrerequisiteValidator` data-driven
- **Fecha:** 2026-12-21
- **Estado:** Aprobado
- **Contexto:** Por recomendación pedagógica (validada en el jurado previo), antes de practicar un tema avanzado se verifica brevemente el dominio de los temas previos, y al escalar a múltiples grados nunca deben mezclarse preguntas de una banda en otra.
- **Decisión:** Cada banda almacena su banco aislado en `res://data/curriculum/bands/<band_id>/questions.json` y declara sus temas, orden y `prerequisites` en `res://data/curriculum/bands.json`. El servicio `PrerequisiteValidator` evalúa **1 pregunta `difficulty == 0` de la banda activa** por prerrequisito pendiente, persistiendo el desbloqueo en `PersistenceService` y ofreciendo "Repasar [tema]" o "Reintentar" si falla.

### ADR-008 — Enfoque visual 2.5D Híbrido (Diorama 3D estilizado + UI/Minijuegos 2D)
- **Fecha:** 2026-12-21
- **Estado:** Aprobado
- **Contexto:** Se busca alto atractivo visual en Steam con temática de dinosaurios para todas las edades sin sacrificar la legibilidad matemática ni multiplicar el tiempo de modelado 3D de un juego 3D completo.
- **Decisión:** El tablero principal (`features/board/`) se construye como diorama 3D *low-poly* estilizado (`Path3D`, `Camera3D` inclinada, iluminación cálida y dado 3D, con modelos `.glb` en `res://assets/models_3d/`), mientras los menús, la pizarra, el examen final y los minijuegos usan UI/escenas 2D limpias (con opción de añadir micro-escenas 3D vía `SubViewport` en el futuro sin cambiar `MinigameBase`).

### ADR-009 — Bancos locales con huella criptográfica, generador por semilla y Modo Fiesta (Local + Steam Lobbies)
- **Fecha:** 2026-12-21
- **Estado:** Aprobado
- **Contexto:** Se quiere mantener compatibilidad 100% offline en Steam/Steam Deck sin pagar servidores ni Supabase, y al mismo tiempo preparar un Modo Fiesta estilo *Mario Party* (local y online) sin discrepancias entre jugadores.
- **Decisión:** Los bancos viven localmente en JSON y se actualizan vía parches gratuitos de SteamPipe. `QuestionGenerator` añade generación determinística por semilla (`match_seed`) y una huella SHA-256 corta (`curriculum_fingerprint`) para validar versiones al entrar a un Lobby. El tablero se diseña desde Fase 4 sobre `players[]` (1 a 4) y los contratos `MinigameContext`/`MinigameResult` incluyen `match_seed` y `player_id`. El multijugador online P2P gratuito (*Steam Lobbies* + *Steam Networking Sockets* vía GodotSteam) se implementa en **Fase 8B** con rondas autoritativas por Host.
