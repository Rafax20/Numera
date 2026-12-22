class_name DisplaySettingsService
extends RefCounted

## Servicio puro para guardar, cargar y aplicar preferencias de pantalla.

const CONFIG_PATH: String = "user://config_display.cfg"
const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
]


static func get_resolution_labels() -> Array[String]:
	var labels: Array[String] = []
	for res: Vector2i in RESOLUTIONS:
		labels.append("%d x %d" % [res.x, res.y])
	return labels


static func load_settings(path: String = CONFIG_PATH) -> Dictionary:
	var cfg := ConfigFile.new()
	var fullscreen: bool = false
	var resolution_index: int = 0
	if cfg.load(path) == OK:
		fullscreen = bool(cfg.get_value("display", "fullscreen", false))
		resolution_index = clampi(int(cfg.get_value("display", "resolution_index", 0)), 0, RESOLUTIONS.size() - 1)
	return {
		"fullscreen": fullscreen,
		"resolution_index": resolution_index,
	}


static func save_settings(fullscreen: bool, resolution_index: int, path: String = CONFIG_PATH) -> Error:
	var cfg := ConfigFile.new()
	var clamped_idx: int = clampi(resolution_index, 0, RESOLUTIONS.size() - 1)
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.set_value("display", "resolution_index", clamped_idx)
	return cfg.save(path)


static func apply_settings(fullscreen: bool, resolution_index: int) -> void:
	if DisplayServer.get_name() == "headless" or OS.has_feature("web"):
		return
	var clamped_idx: int = clampi(resolution_index, 0, RESOLUTIONS.size() - 1)
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		var target_size: Vector2i = RESOLUTIONS[clamped_idx]
		DisplayServer.window_set_size(target_size)


static func load_and_apply(path: String = CONFIG_PATH) -> Dictionary:
	var settings: Dictionary = load_settings(path)
	apply_settings(bool(settings.get("fullscreen", false)), int(settings.get("resolution_index", 0)))
	return settings
