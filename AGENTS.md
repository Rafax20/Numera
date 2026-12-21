# Reglas para Agentes de IA (`Nuevo_Juego`)

Este repositorio sigue una **arquitectura estricta y documentada**. Antes de proponer cambios, refactorizar o escribir una sola línea de código, cumple obligatoriamente este protocolo.

## 1. Lectura obligatoria al iniciar cualquier sesión
1. Lee [RECETA_DESARROLLO.md](RECETA_DESARROLLO.md) para conocer la arquitectura, contratos, fases y estándares.
2. Lee [ESTADO_PROYECTO.md](ESTADO_PROYECTO.md) para confirmar la **fase actual**, qué está completado y qué ADRs están vigentes.
3. No avances a una fase posterior si los criterios de aceptación (*Done*) de la fase actual no están cumplidos y verificados.

## 2. Reglas inquebrantables
- **Política *clean-room* (Propiedad Intelectual):** Está estrictamente prohibido copiar archivos, scripts, escenas, imágenes, audios, videos, nombres de personajes, marcas o textos de `El_Camino_Matematico` o de terceros. Todo el código y los activos deben crearse desde cero.
- **Estructura y nomenclatura:** Respeta el árbol de carpetas de `RECETA_DESARROLLO.md`. Usa `snake_case` estricto en ASCII (sin espacios, tildes ni `ñ`) para carpetas, archivos y acciones de entrada (`InputMap`). Reserva `PascalCase` únicamente para `class_name`.
- **Registro cerrado de Autoloads:** No crees, renombres ni elimines Autoloads fuera de los **7 Autoloads oficiales** (`AppConfig`, `SessionManager`, `ContentRepository`, `AdaptiveEngine`, `PersistenceService`, `AudioManager`, `SceneRouter`) sin registrar y aprobar antes un ADR en `ESTADO_PROYECTO.md`.
- **Contrato único de minijuegos:** Todo minijuego hereda de `MinigameBase`, recibe un `MinigameContext` y emite `minigame_finished(result: MinigameResult)`. Ningún minijuego puede tener su propio banco de respaldo con esquema distinto ni modificar directamente casillas, monedas, logros, archivos o red.
- **Fuente única de preguntas:** Todo el contenido pedagógico pasa por `ContentRepository` bajo el esquema único `QuestionData`.
- **Cero secretos en el repositorio:** Está prohibido escribir API keys, tokens, contraseñas en texto plano o URLs con credenciales en archivos `.gd`, `.tscn`, `.tres`, `.json` o `.cfg`. Usa `.env.example` y variables locales fuera de control de versiones.
- **Enfoque *Offline-First* (Steam PC):** El juego debe arrancar y ser 100% jugable sin conexión a internet, sin login obligatorio y sin depender de servidores externos. La nube (Steam Cloud / Modo Aula opcional) y el tutor IA se acoplan como adaptadores opcionales.
- **Compatibilidad multiplataforma:** Usa tipado estático en GDScript 4, evita emojis Unicode sin soporte garantizado en las fuentes del proyecto y configura `mouse_filter = Control.MOUSE_FILTER_IGNORE` en etiquetas e iconos hijos de botones.
- **Actualización continua de Godot 4.x:** El proyecto no se congela en una versión fija; al subir a una nueva versión estable de Godot 4.x, sigue el protocolo de migración segura de `RECETA_DESARROLLO.md` (rama de respaldo en Git, verificación de plugins/export templates y actualización de `ESTADO_PROYECTO.md`).

## 3. Reglas de código y escenas
- Sigue el principio **"Señales hacia arriba, llamadas hacia abajo"**: prohíbe cadenas frágiles como `get_parent().get_parent()`.
- Mantén los Autoloads por debajo de **250 líneas** cada uno; delega lógica pura a `res://core/services/` y datos a `res://data/`.
- Carga texturas del álbum coleccionable de forma diferida (*lazy loading*) solo para la página visible.

## 4. Cierre obligatorio de cada tarea
Al terminar cualquier cambio o hito:
1. Verifica que el proyecto arranque sin errores ni advertencias críticas en la versión estable activa de Godot 4.x registrada en ESTADO_PROYECTO.md.
2. Verifica que el flujo modificado funcione en modo offline.
3. Actualiza [ESTADO_PROYECTO.md](ESTADO_PROYECTO.md) (checklists, registro de minijuegos/autoloads y, si cambió una regla de arquitectura, agrega un nuevo ADR).
