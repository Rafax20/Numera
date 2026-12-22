# Checklist de Accesibilidad, QA y Exportacion — Numera

## 1. Offline-First y Propiedad Intelectual (*Clean-Room*)
- [x] El juego arranca y es 100% jugable sin internet ni login obligatorio.
- [x] Persistencia atomica local en `user://saves/` con respaldo `.bak` y union monotonica.
- [x] Cero secretos, API keys o rutas locales en archivos `.gd`, `.tscn`, `.tres`, `.json`, `.cfg`, `.yml`.
- [x] Todos los sprites SVG (24 laminas + 8 logros) y SFX WAV (6 archivos) son 100% originales.
- [x] Los 7 autoloads oficiales se mantienen cerrados y por debajo de 250 lineas cada uno.

## 2. Accesibilidad y Controles
- [x] Sin emojis Unicode crudos en UI, JSON ni escenas (ASCII puro en fuentes del motor).
- [x] Hijos `Label`, `TextureRect` y `RichTextLabel` de todo `BaseButton` usan `mouse_filter = MOUSE_FILTER_IGNORE` (auditado automaticamente en `test_phase8_e2e.gd`).
- [x] Modales principales (`ProfileModal`, `SettingsModal`, `PracticeSelectorModal`, `TutorAssistantModal`, `PackOpeningModal`, `Scratchpad`) se cierran con `Esc` (`ui_cancel`).
- [x] Tablero permite lanzar el dado con `Enter` o `Espacio` (`submit`).
- [x] Atajos en minijuegos: `1-4` en `arcade_targets`, `1-3` en `cockpit_choice`, flechas/AD en `conveyor_sort`.
- [x] Sin etiqueta "primaria" ni tono infantilizante en titulo, menu o paneles.

## 3. Exportacion PC (Steam) y Web (Opcional)
- [x] `export_presets.cfg` configurado para `Windows Desktop`, `Linux` y `Web` (`GL Compatibility`).
- [x] Exclusiones configuradas en `.pck`: `.env`, `.env.local`, `steam_appid.txt`, `tests/*`, `*.md`.
- [ ] Descargar en Godot Editor (**Editor -> Manage Export Templates**) las plantillas **Desktop** de la version activa (`4.8.stable`) para generar `build/windows/numera.exe` y `build/linux/numera.x86_64`.
- [ ] Ejecutar el binario compilado al menos 5 minutos en modo offline (y desde cliente Steam en Fase 9).
- [ ] Verificar resoluciones `1280x720`, `1600x900`, `1920x1080`, `1280x800` (Steam Deck) y pantalla completa.

## 4. Pruebas Automatizadas (Godot 4.8-stable CLI)
- [x] Runner CLI (`res://tests/run_smoke_cli.gd`) incluye suites Fase 1 a Fase 8 E2E.
- [x] Arranque limpio sin warnings ni fugas de RIDs en `main_menu.tscn`, `board_25d.tscn`, `album_scene.tscn`, `teacher_panel.tscn` y `tutorials_scene.tscn`.
