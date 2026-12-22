# Guia Paso a Paso — Publicacion Comercial de Numera en Steam (Fase 9)

Todo el codigo de **Numera** (Fases 0–8B) y el adaptador **Steamworks offline-safe** ya estan listos. Esta guia cubre los pasos externos que debes completar personalmente para publicar en Steam.

---

## 1. Exportar ejecutables Desktop (Windows y Linux)
1. En Godot **4.8-stable** abre **Editor -> Manage Export Templates** y descarga las plantillas **Desktop** de `4.8.stable` (actualmente solo estan instaladas Android/iOS).
2. Verifica [export_presets.cfg](export_presets.cfg) (ya excluye `.env`, `.env.local`, `steam_appid.txt`, `tests/*`, `steam/*`, `*.md`).
3. Exporta desde Godot o por consola:
   ```powershell
   & "$godot" --headless --path . --export-release "Windows Desktop" build/windows/numera.exe
   & "$godot" --headless --path . --export-release "Linux" build/linux/numera.x86_64
   ```
4. Prueba `build/windows/numera.exe` en modo offline al menos 5 minutos (Flujo individual + Modo Fiesta 2–4 + Album + Panel).

---

## 2. Integracion opcional de GodotSteam (Logros, Cloud y Lobbies en vivo)
Numera funciona al 100% **sin** GodotSteam. Si deseas activar Steamworks en vivo:
1. Instala la GDExtension **GodotSteam** compatible con Godot `4.8-stable` en `res://addons/godotsteam/`.
2. Crea un archivo `.env` local (ignorado por Git) basado en `.env.example`:
   ```env
   NUMERA_STEAM_ENABLED=true
   NUMERA_STEAM_APP_ID=<TU_APP_ID_REAL>
   ```
3. `SteamworksAdapter` y `SteamLobbyAdapter` detectan automaticamente `Engine.has_singleton("Steam")` sin modificar el codigo del juego.
4. Para pruebas locales en el editor, crea `steam_appid.txt` con tu AppID (ignorado por Git y excluido del `.pck`).

---

## 3. Registro Steamworks Partner y verificaciones (Venezuela)
1. Ingresa en `https://partner.steamgames.com/` como **Individual / Sole Proprietor** usando tu **nombre legal exacto** (sin seudonimo).
2. Firma digitalmente el **NDA** y el **Steam Distribution Agreement**.
3. Paga la tarifa **Steam Direct ($100 USD)** desde el checkout normal de Steam (tarjeta internacional; no Steam Wallet). Valve la reembolsa al superar **$1,000 USD** en ingresos brutos ajustados.
4. Completa las 3 verificaciones (pueden tardar hasta 30 dias):
   - **KYC de identidad:** usa **pasaporte vigente** (evita bloqueos por falta de MRZ).
   - **Entrevista fiscal W-8BEN:** formulario web automatizado; ingresa tu **RIF personal** como *Foreign TIN*.
   - **Cuenta bancaria:** cuenta internacional en **USD** capaz de recibir **transferencias SWIFT** a tu mismo nombre legal letra por letra (Mercantil Venezuela suele bloquear SWIFT entrante; Binance y PayPal no sirven para cobrar ganancias de Steam).

---

## 4. Configurar Tienda, Logros y Steam Auto-Cloud
1. Usa el borrador bilingue en [steam/store_copy_es_en.md](steam/store_copy_es_en.md).
2. Prepara las capsulas requeridas por Steamworks:
   - Header Capsule (`920x430`), Small Capsule (`462x174`), Main Capsule (`1232x706`), Vertical Capsule (`748x896`)
   - Library Capsule (`600x900`), Library Hero (`3840x1240`), Library Logo (`1280x720` PNG transparente)
   - Minimo 5 capturas (`1920x1080`) + 1 trailer con gameplay real (sin marcas de terceros).
3. Crea los 8 logros en Steamworks usando exactamente los `api_name` de [steam/achievements_steamworks.json](steam/achievements_steamworks.json) (`ACH_VALLEY_CLEAR` .. `ACH_COIN_SAVER`) y sube los 8 iconos `ach_01..08`.
4. Configura **Steam Auto-Cloud** con las rutas de `steam/achievements_steamworks.json`:
   - Windows: `%APPDATA%\Godot\app_userdata\Numera\saves` (`*.json`)
   - Linux: `~/.local/share/godot/app_userdata/Numera/saves` (`*.json`)
5. Completa la encuesta de clasificacion por edad y la declaracion de contenido IA (si agregas voz o arte IA pre-generado).

---

## 5. Subir build con SteamPipe y lanzar
1. Copia las plantillas de `steam/` y reemplaza `<APP_ID>`, `<DEPOT_WIN_ID>` y `<DEPOT_LINUX_ID>` con los IDs reales asignados por Steamworks (nunca subas credenciales al repositorio).
2. Ejecuta SteamCMD:
   ```powershell
   steamcmd +login <TU_USUARIO_STEAMWORKS> +run_app_build steam/app_build_local.vdf +quit
   ```
3. Asigna el build a tu rama `default` (o `beta` para pruebas) en Steamworks y prueba el juego **lanzado directamente desde el cliente de Steam al menos 5 minutos**.
4. Respeta los plazos obligatorios de Valve:
   - Revision de tienda y build: planifica **7+ dias habiles** por revision.
   - Espera minima de **21 dias** desde el pago de Steam Direct (primer titulo).
   - Pagina en estado **"Proximamente" (*Coming Soon*) al menos 2 semanas** antes del lanzamiento.
5. Cuando todo este aprobado, presiona manualmente **"Release App"** en Steamworks.
