extends Node

## Autoload 1/7: Configuracion local de entorno y banderas de plataforma.
## Cero secretos en repositorio; funciona 100% offline sin archivo .env.

const ENV_LOCAL_PATH: String = "res://.env"

var dev_mode: bool = false
var offline_only: bool = true
var steam_enabled: bool = false
var steam_app_id: int = 0
var classroom_enabled: bool = false
var classroom_url: String = ""
var classroom_anon_key: String = ""
var tutor_proxy_url: String = ""


func _ready() -> void:
	_load_optional_local_env()
	if OS.has_feature("web"):
		offline_only = true
		steam_enabled = false
	elif steam_enabled and not offline_only:
		SteamworksAdapter.init_steam_if_available(steam_app_id)


func _load_optional_local_env() -> void:
	if not FileAccess.file_exists(ENV_LOCAL_PATH):
		return
	var file := FileAccess.open(ENV_LOCAL_PATH, FileAccess.READ)
	if file == null:
		return
	while not file.eof_reached():
		var line := file.get_line().strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		var sep_idx := line.find("=")
		if sep_idx <= 0:
			continue
		var key := line.substr(0, sep_idx).strip_edges()
		var value := line.substr(sep_idx + 1).strip_edges()
		_apply_env_value(key, value)
	file.close()


func _apply_env_value(key: String, value: String) -> void:
	match key:
		"NUMERA_DEV_MODE":
			dev_mode = value.to_lower() in ["true", "1", "yes"]
		"NUMERA_STEAM_ENABLED":
			steam_enabled = value.to_lower() in ["true", "1", "yes"]
			if steam_enabled:
				offline_only = false
		"NUMERA_STEAM_APP_ID":
			if value.is_valid_int():
				steam_app_id = absi(value.to_int())
		"NUMERA_CLASSROOM_URL":
			classroom_url = value
			classroom_enabled = not classroom_url.is_empty()
		"NUMERA_CLASSROOM_ANON_KEY":
			classroom_anon_key = value
		"NUMERA_TUTOR_PROXY_URL":
			tutor_proxy_url = value


func is_web_build() -> bool:
	return OS.has_feature("web")


func is_desktop_build() -> bool:
	return OS.has_feature("windows") or OS.has_feature("linux") or OS.has_feature("macos")
