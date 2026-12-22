class_name SteamworksAdapter
extends RefCounted

## Adaptador opcional de Steamworks (GodotSteam) 100% offline-safe.
## Sin GodotSteam instalado, todas las llamadas degradan silenciosamente sin errores.


static func is_godotsteam_installed() -> bool:
	return Engine.has_singleton("Steam")


static func is_steam_running() -> bool:
	if not is_godotsteam_installed():
		return false
	var steam: Object = Engine.get_singleton("Steam")
	if steam == null or not steam.has_method("isSteamRunning"):
		return false
	return bool(steam.call("isSteamRunning"))


static func init_steam_if_available(app_id: int = 0) -> Dictionary:
	if not is_godotsteam_installed():
		return {
			"initialized": false,
			"offline_fallback": true,
			"status": "offline_mode",
		}
	var steam: Object = Engine.get_singleton("Steam")
	if steam == null or not steam.has_method("steamInitEx"):
		return {
			"initialized": false,
			"offline_fallback": true,
			"status": "missing_steam_init_ex",
		}
	if app_id > 0:
		OS.set_environment("SteamAppId", str(app_id))
		OS.set_environment("SteamGameId", str(app_id))
	var init_res: Variant = steam.call("steamInitEx", false)
	if init_res is Dictionary:
		var dict: Dictionary = init_res as Dictionary
		var ok: bool = int(dict.get("status", -1)) == 0
		return {
			"initialized": ok,
			"offline_fallback": not ok,
			"status": str(dict.get("verbal", "ok" if ok else "init_failed")),
		}
	return {
		"initialized": bool(init_res),
		"offline_fallback": not bool(init_res),
		"status": "ok" if bool(init_res) else "init_failed",
	}


static func get_achievement_api_name(ach_id: int) -> String:
	var entry: Dictionary = MetagameCatalogService.find_achievement_by_id(ach_id)
	return str(entry.get("steam_api_name", "")).strip_edges()


static func sync_achievement_unlock(ach_id: int) -> bool:
	var api_name: String = get_achievement_api_name(ach_id)
	if api_name.is_empty() or not is_steam_running():
		return false
	var steam: Object = Engine.get_singleton("Steam")
	if steam == null or not steam.has_method("setAchievement"):
		return false
	steam.call("setAchievement", api_name)
	if steam.has_method("storeStats"):
		steam.call("storeStats")
	return true


static func get_cloud_relative_path(profile_id: String) -> String:
	var clean: String = profile_id.strip_edges().to_lower()
	if clean.is_empty():
		clean = "default"
	var regex: RegEx = RegEx.new()
	regex.compile("[^a-z0-9_-]")
	clean = regex.sub(clean, "_", true)
	return "saves/%s.json" % clean


static func sync_profile_to_cloud(profile_id: String, json_text: String) -> bool:
	if json_text.is_empty() or not is_steam_running():
		return false
	var steam: Object = Engine.get_singleton("Steam")
	if steam == null or not steam.has_method("isCloudEnabledForApp") or not steam.has_method("fileWrite"):
		return false
	if not bool(steam.call("isCloudEnabledForApp")):
		return false
	var rel_path: String = get_cloud_relative_path(profile_id)
	var buffer: PackedByteArray = json_text.to_utf8_buffer()
	return bool(steam.call("fileWrite", rel_path, buffer, buffer.size()))


static func get_steam_persona_name() -> String:
	if not is_steam_running():
		return ""
	var steam: Object = Engine.get_singleton("Steam")
	if steam == null or not steam.has_method("getPersonaName"):
		return ""
	return str(steam.call("getPersonaName"))
