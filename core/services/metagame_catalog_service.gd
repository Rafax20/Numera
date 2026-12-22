class_name MetagameCatalogService
extends RefCounted

## Lectura y validacion de catalogos JSON (solo metadatos; nunca precarga texturas).

const COLLECTIBLES_PATH: String = "res://data/collectibles/catalog.json"
const ACHIEVEMENTS_PATH: String = "res://data/achievements/catalog.json"
const DEFAULT_PAGE_SIZE: int = 6
const VALID_RARITIES: Array[String] = ["comun", "raro", "epico"]


static func load_collectibles(path: String = COLLECTIBLES_PATH) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not FileAccess.file_exists(path):
		return result
	var raw: Variant = JsonStorageService.load_json_variant(path)
	if not (raw is Array):
		return result
	for entry: Variant in (raw as Array):
		if entry is Dictionary:
			result.append((entry as Dictionary).duplicate(true))
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("id", 0)) < int(b.get("id", 0))
	)
	return result


static func get_page_count(items: Array[Dictionary], page_size: int = DEFAULT_PAGE_SIZE) -> int:
	var safe_size: int = maxi(1, page_size)
	if items.is_empty():
		return 1
	return int(ceil(float(items.size()) / float(safe_size)))


static func get_page_items(
	items: Array[Dictionary],
	page_index: int,
	page_size: int = DEFAULT_PAGE_SIZE
) -> Array[Dictionary]:
	var safe_size: int = maxi(1, page_size)
	var pages: int = get_page_count(items, safe_size)
	var clamped_page: int = clampi(page_index, 0, pages - 1)
	var start: int = clamped_page * safe_size
	var end_idx: int = mini(start + safe_size, items.size())
	var slice_items: Array[Dictionary] = []
	for i: int in range(start, end_idx):
		slice_items.append(items[i])
	return slice_items


static func load_achievements(path: String = ACHIEVEMENTS_PATH) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not FileAccess.file_exists(path):
		return result
	var raw: Variant = JsonStorageService.load_json_variant(path)
	if not (raw is Array):
		return result
	for entry: Variant in (raw as Array):
		if entry is Dictionary:
			result.append((entry as Dictionary).duplicate(true))
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("id", 0)) < int(b.get("id", 0))
	)
	return result


static func find_achievement_by_id(ach_id: int, path: String = ACHIEVEMENTS_PATH) -> Dictionary:
	var list: Array[Dictionary] = load_achievements(path)
	for entry: Dictionary in list:
		if int(entry.get("id", -1)) == ach_id:
			return entry
	return {}


static func validate_collectibles_catalog(path: String = COLLECTIBLES_PATH) -> Dictionary:
	var items: Array[Dictionary] = load_collectibles(path)
	var errors: Array[String] = []
	var seen_ids: Dictionary = {}
	for entry: Dictionary in items:
		var cid: int = int(entry.get("id", 0))
		var name_text: String = str(entry.get("name", "")).strip_edges()
		var group_id: String = str(entry.get("group_id", "")).strip_edges()
		var rarity: String = str(entry.get("rarity", "")).strip_edges().to_lower()
		var tex_path: String = str(entry.get("texture_path", "")).strip_edges()
		if cid <= 0 or seen_ids.has(cid):
			errors.append("ID invalido o duplicado: %d" % cid)
		else:
			seen_ids[cid] = true
		if name_text.is_empty() or group_id.is_empty():
			errors.append("Collectible %d sin nombre o grupo" % cid)
		if not VALID_RARITIES.has(rarity):
			errors.append("Collectible %d rareza invalida: %s" % [cid, rarity])
		if tex_path.is_empty() or not FileAccess.file_exists(tex_path):
			errors.append("Collectible %d textura faltante: %s" % [cid, tex_path])
	return {"valid": errors.is_empty(), "count": items.size(), "errors": errors}


static func validate_achievements_catalog(path: String = ACHIEVEMENTS_PATH) -> Dictionary:
	var items: Array[Dictionary] = load_achievements(path)
	var errors: Array[String] = []
	var seen_ids: Dictionary = {}
	var seen_codes: Dictionary = {}
	var seen_steam: Dictionary = {}
	for entry: Dictionary in items:
		var aid: int = int(entry.get("id", 0))
		var code: String = str(entry.get("code", "")).strip_edges()
		var steam_name: String = str(entry.get("steam_api_name", "")).strip_edges()
		var title: String = str(entry.get("title", "")).strip_edges()
		var icon_path: String = str(entry.get("icon_path", "")).strip_edges()
		if aid <= 0 or seen_ids.has(aid):
			errors.append("Achievement ID invalido o duplicado: %d" % aid)
		else:
			seen_ids[aid] = true
		if code.is_empty() or seen_codes.has(code):
			errors.append("Achievement code invalido o duplicado: %s" % code)
		else:
			seen_codes[code] = true
		if steam_name.is_empty() or seen_steam.has(steam_name):
			errors.append("Achievement steam_api_name invalido o duplicado: %s" % steam_name)
		else:
			seen_steam[steam_name] = true
		if title.is_empty():
			errors.append("Achievement %d sin titulo" % aid)
		if icon_path.is_empty() or not FileAccess.file_exists(icon_path):
			errors.append("Achievement %d icono faltante: %s" % [aid, icon_path])
	return {"valid": errors.is_empty(), "count": items.size(), "errors": errors}
