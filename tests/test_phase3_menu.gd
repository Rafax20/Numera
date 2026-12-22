class_name TestPhase3Menu
extends RefCounted

## Pruebas automatizadas de Fase 3: ajustes de pantalla, perfiles locales y escenas del menu.


static func run_all() -> Dictionary:
	var stats: Dictionary = {"passed": 0, "failed": 0}
	var details: Array[String] = []

	var record: Callable = func(test_name: String, ok: bool, msg: String = "") -> void:
		if ok:
			stats["passed"] = int(stats["passed"]) + 1
			details.append("[PASS] " + test_name)
		else:
			stats["failed"] = int(stats["failed"]) + 1
			details.append("[FAIL] " + test_name + (" - " + msg if not msg.is_empty() else ""))

	# 1. DisplaySettingsService round-trip
	var disp_path: String = "user://_smoke_display.cfg"
	var save_err: Error = DisplaySettingsService.save_settings(true, 2, disp_path)
	var loaded_disp: Dictionary = DisplaySettingsService.load_settings(disp_path)
	if FileAccess.file_exists(disp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(disp_path))
	record.call(
		"DisplaySettingsService guarda y recupera ajustes",
		save_err == OK and bool(loaded_disp.get("fullscreen", false)) and int(loaded_disp.get("resolution_index", -1)) == 2
	)

	# 2. PersistenceService: last_profile_id y listado seguro
	var ps_script: GDScript = load("res://core/autoloads/persistence_service.gd") as GDScript
	var ps: Node = ps_script.new()
	var sess_path: String = "user://_smoke_session.cfg"
	var sess_err: Error = int(ps.call("save_last_profile_id", "Alex_01", sess_path)) as Error
	var last_id: String = str(ps.call("load_last_profile_id", sess_path))
	if FileAccess.file_exists(sess_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(sess_path))
	var profile_entries: Array = ps.call("list_profiles") as Array
	ps.free()
	record.call(
		"PersistenceService guarda/lee ultimo perfil y lista perfiles",
		sess_err == OK and last_id == "alex_01" and profile_entries.size() >= 1
	)

	# 3. Carga e inspeccion de escenas de Fase 3 + regla MOUSE_FILTER_IGNORE en hijos de botones
	var scene_paths: Array[String] = [
		"res://features/menu/main_menu.tscn",
		"res://features/menu/profile_modal.tscn",
		"res://features/menu/settings_modal.tscn",
		"res://features/menu/practice_selector_modal.tscn",
		"res://features/board/board_placeholder.tscn",
	]
	var bad_nodes: Array[String] = []
	var all_loaded: bool = true
	for spath: String in scene_paths:
		var packed: PackedScene = load(spath) as PackedScene
		if packed == null:
			all_loaded = false
			bad_nodes.append("No cargo: " + spath)
			continue
		var inst: Node = packed.instantiate()
		if inst == null:
			all_loaded = false
			bad_nodes.append("No instancio: " + spath)
			continue
		_check_button_children(inst, spath, bad_nodes)
		inst.free()

	record.call("Escenas de Fase 3 cargan limpias", all_loaded, ", ".join(bad_nodes))
	record.call("Hijos Label/TextureRect de botones usan MOUSE_FILTER_IGNORE", bad_nodes.is_empty(), ", ".join(bad_nodes))

	return {"passed": int(stats["passed"]), "failed": int(stats["failed"]), "details": details}


static func _check_button_children(node: Node, scene_path: String, bad_nodes: Array[String]) -> void:
	if node is BaseButton:
		for child: Node in node.get_children():
			if (child is Label or child is TextureRect or child is RichTextLabel):
				if (child as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
					bad_nodes.append("%s:%s" % [scene_path.get_file(), child.name])
	for child: Node in node.get_children():
		_check_button_children(child, scene_path, bad_nodes)
