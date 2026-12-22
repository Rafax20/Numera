extends Node

## Autoload 5/7: Persistencia local atomica offline-first con union monotonica.
## Los adaptadores opcionales (Steam Cloud / Modo Aula) se acoplan en sync_if_enabled().

signal profile_saved(profile_id: String)
signal profile_loaded(profile: PlayerProfile)
signal collections_updated

const SAVES_DIR: String = "user://saves"
const SESSION_CFG_PATH: String = "user://config_session.cfg"


func get_profile_path(profile_id: String) -> String:
	var safe_id := profile_id.strip_edges().to_lower()
	if safe_id.is_empty():
		safe_id = "default"
	var regex := RegEx.new()
	regex.compile("[^a-z0-9_-]")
	safe_id = regex.sub(safe_id, "_", true)
	return SAVES_DIR.path_join(safe_id + ".json")


func save_profile(profile: PlayerProfile) -> Error:
	if profile == null:
		return ERR_INVALID_PARAMETER

	var file_path := get_profile_path(profile.profile_id)
	var existing_data := JsonStorageService.load_json_with_fallback(file_path)
	if not existing_data.is_empty():
		var prev_collectibles: Variant = existing_data.get("collectibles_owned", [])
		var prev_achievements: Variant = existing_data.get("achievements_owned", [])
		if prev_collectibles is Array:
			profile.collectibles_owned = JsonStorageService.merge_unique_ints(
				profile.collectibles_owned,
				prev_collectibles as Array
			)
		if prev_achievements is Array:
			profile.achievements_owned = JsonStorageService.merge_unique_ints(
				profile.achievements_owned,
				prev_achievements as Array
			)

	profile.saved_at_unix = int(Time.get_unix_time_from_system())
	var err := JsonStorageService.save_json_atomic(file_path, profile.to_dict())
	if err == OK:
		profile_saved.emit(profile.profile_id)
	return err


func load_profile(profile_id: String, default_name: String = "Jugador") -> PlayerProfile:
	var file_path := get_profile_path(profile_id)
	var data := JsonStorageService.load_json_with_fallback(file_path)
	var profile: PlayerProfile
	if data.is_empty():
		profile = PlayerProfile.create_default(profile_id, default_name)
	else:
		profile = PlayerProfile.from_dict(data)
		profile.profile_id = profile_id.strip_edges().to_lower()
	profile_loaded.emit(profile)
	return profile


func add_collectibles(profile: PlayerProfile, ids: Array) -> Array[int]:
	var added: Array[int] = []
	for raw_id in ids:
		var cid := int(raw_id)
		if not profile.collectibles_owned.has(cid):
			profile.collectibles_owned.append(cid)
			added.append(cid)
	profile.collectibles_owned.sort()
	if not added.is_empty():
		save_profile(profile)
		collections_updated.emit()
	return added


func unlock_achievement(profile: PlayerProfile, achievement_id: int) -> bool:
	if profile.achievements_owned.has(achievement_id):
		return false
	profile.achievements_owned.append(achievement_id)
	profile.achievements_owned.sort()
	save_profile(profile)
	if AppConfig != null and AppConfig.steam_enabled and not AppConfig.offline_only:
		SteamworksAdapter.sync_achievement_unlock(achievement_id)
	collections_updated.emit()
	return true


func record_attempt(profile: PlayerProfile, attempt: AttemptRecord) -> Error:
	if profile == null or attempt == null:
		return ERR_INVALID_PARAMETER
	profile.append_attempt(attempt)
	return save_profile(profile)


func list_profiles() -> Array[Dictionary]:
	var profiles: Array[Dictionary] = []
	var abs_dir: String = ProjectSettings.globalize_path(SAVES_DIR)
	if DirAccess.dir_exists_absolute(abs_dir):
		var dir: DirAccess = DirAccess.open(SAVES_DIR)
		if dir != null:
			dir.list_dir_begin()
			var file_name: String = dir.get_next()
			while not file_name.is_empty():
				if not dir.current_is_dir() and file_name.ends_with(".json") and not file_name.begins_with("_smoke"):
					var data: Dictionary = JsonStorageService.load_json_with_fallback(SAVES_DIR.path_join(file_name))
					if not data.is_empty():
						profiles.append({
							"profile_id": str(data.get("profile_id", file_name.get_basename())),
							"display_name": str(data.get("display_name", "Jugador")),
							"coins": int(data.get("coins", 0)),
							"active_band_id": str(data.get("active_band_id", "band_1")),
						})
				file_name = dir.get_next()
			dir.list_dir_end()
	if profiles.is_empty():
		profiles.append({
			"profile_id": "default",
			"display_name": "Jugador",
			"coins": 0,
			"active_band_id": "band_1",
		})
	profiles.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a.get("display_name", "")).to_lower() < str(b.get("display_name", "")).to_lower()
	)
	return profiles


func save_last_profile_id(profile_id: String, cfg_path: String = SESSION_CFG_PATH) -> Error:
	var cfg := ConfigFile.new()
	var clean_id: String = profile_id.strip_edges().to_lower()
	if clean_id.is_empty():
		clean_id = "default"
	cfg.set_value("session", "last_profile_id", clean_id)
	return cfg.save(cfg_path)


func load_last_profile_id(cfg_path: String = SESSION_CFG_PATH) -> String:
	var cfg := ConfigFile.new()
	if cfg.load(cfg_path) == OK:
		var raw_id: String = str(cfg.get_value("session", "last_profile_id", "default")).strip_edges().to_lower()
		if not raw_id.is_empty():
			return raw_id
	return "default"


func sync_if_enabled(profile: PlayerProfile = null) -> void:
	if AppConfig.offline_only or not AppConfig.steam_enabled or profile == null:
		return
	var json_text: String = JSON.stringify(profile.to_dict())
	SteamworksAdapter.sync_profile_to_cloud(profile.profile_id, json_text)
