class_name TestPhase9Steam
extends RefCounted

## Pruebas automatizadas de Fase 9: SteamworksAdapter offline-safe, logros 1:1 y kit SteamPipe.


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

	# 1. Comportamiento offline-safe de SteamworksAdapter
	var init_res: Dictionary = SteamworksAdapter.init_steam_if_available(0)
	var cloud_path: String = SteamworksAdapter.get_cloud_relative_path("Alex_01")
	var ach_sync: bool = SteamworksAdapter.sync_achievement_unlock(1)
	var cloud_sync: bool = SteamworksAdapter.sync_profile_to_cloud("Alex_01", "{}")
	var persona: String = SteamworksAdapter.get_steam_persona_name()
	var offline_ok: bool = (not SteamworksAdapter.is_godotsteam_installed())
	offline_ok = offline_ok and bool(init_res.get("offline_fallback", false))
	offline_ok = offline_ok and cloud_path == "saves/alex_01.json"
	offline_ok = offline_ok and (not ach_sync) and (not cloud_sync) and persona.is_empty()
	record.call("SteamworksAdapter degrada de forma segura en modo offline y sanitiza rutas Cloud", offline_ok)

	# 2. Mapeo 1:1 de los 8 logros entre catalogo local y steam/achievements_steamworks.json
	var local_achs: Array[Dictionary] = MetagameCatalogService.load_achievements()
	var steam_json: Variant = JsonStorageService.load_json_variant("res://steam/achievements_steamworks.json")
	var map_ok: bool = local_achs.size() == 8 and (steam_json is Dictionary)
	if map_ok:
		var steam_list: Variant = (steam_json as Dictionary).get("achievements", [])
		map_ok = steam_list is Array and (steam_list as Array).size() == 8
		if map_ok:
			for i: int in range(8):
				var l_entry: Dictionary = local_achs[i]
				var s_entry: Dictionary = (steam_list as Array)[i] as Dictionary
				var aid: int = int(l_entry.get("id", -1))
				var api_local: String = SteamworksAdapter.get_achievement_api_name(aid)
				var api_steam: String = str(s_entry.get("api_name", ""))
				if aid != int(s_entry.get("local_id", -2)) or api_local.is_empty() or api_local != api_steam:
					map_ok = false
	record.call("Los 8 logros coinciden 1:1 entre catalog.json, SteamworksAdapter y achievements_steamworks.json", map_ok)

	# 3. Entregables SteamPipe, copy de tienda y guia existen; export_presets excluye steam/*
	var required_files: Array[String] = [
		"res://steam/app_build_template.vdf",
		"res://steam/depot_windows_template.vdf",
		"res://steam/depot_linux_template.vdf",
		"res://steam/achievements_steamworks.json",
		"res://steam/store_copy_es_en.md",
		"res://GUIA_PUBLICACION_STEAM.md",
	]
	var missing: Array[String] = []
	for rf: String in required_files:
		if not FileAccess.file_exists(rf):
			missing.append(rf)
	var ep_f: FileAccess = FileAccess.open("res://export_presets.cfg", FileAccess.READ)
	var excl_ok: bool = false
	if ep_f != null:
		var txt: String = ep_f.get_as_text()
		ep_f.close()
		excl_ok = txt.count("steam/*") >= 3
	record.call("Kit SteamPipe y guia completos; export_presets.cfg excluye steam/*", missing.is_empty() and excl_ok, ", ".join(missing))

	return {"passed": int(stats["passed"]), "failed": int(stats["failed"]), "details": details}
