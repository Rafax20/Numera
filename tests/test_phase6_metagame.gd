class_name TestPhase6Metagame
extends RefCounted

## Pruebas automatizadas de Fase 6: catalogos, tienda de sobres, union monotonica, logros y lazy loading.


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

	# 1. Validar catalogos JSON y existencia de archivos SVG
	var col_val: Dictionary = MetagameCatalogService.validate_collectibles_catalog()
	var ach_val: Dictionary = MetagameCatalogService.validate_achievements_catalog()
	var col_errs: Array = col_val.get("errors", []) as Array
	var ach_errs: Array = ach_val.get("errors", []) as Array
	record.call(
		"Catalogo de coleccionables valido (24 laminas con SVGs existentes)",
		bool(col_val.get("valid", false)) and int(col_val.get("count", 0)) == 24,
		", ".join(PackedStringArray(col_errs))
	)
	record.call(
		"Catalogo de logros valido (8 logros con SVGs y steam_api_name unicos)",
		bool(ach_val.get("valid", false)) and int(ach_val.get("count", 0)) == 8,
		", ".join(PackedStringArray(ach_errs))
	)

	var catalog: Array[Dictionary] = MetagameCatalogService.load_collectibles()

	# 2. PackShopService: sin monedas, compra normal con carta nueva, album lleno con reembolso
	var poor_profile: PlayerProfile = PlayerProfile.create_default("_smoke_poor", "Poor")
	poor_profile.coins = 10
	var poor_res: Dictionary = PackShopService.open_pack(poor_profile, catalog, 100)
	var poor_ok: bool = not bool(poor_res.get("ok", true)) and poor_profile.coins == 10

	var buyer_profile: PlayerProfile = PlayerProfile.create_default("_smoke_buyer", "Buyer")
	buyer_profile.coins = 50
	var buy_res: Dictionary = PackShopService.open_pack(buyer_profile, catalog, 777)
	var new_ids: Array = buy_res.get("new_ids", []) as Array
	var buy_ok: bool = bool(buy_res.get("ok", false)) and (buy_res.get("drawn_items", []) as Array).size() == 3 and new_ids.size() >= 1
	buy_ok = buy_ok and buyer_profile.coins == (50 - PackShopService.PACK_COST_COINS + int(buy_res.get("refund_coins", 0)))

	var full_profile: PlayerProfile = PlayerProfile.create_default("_smoke_full", "Full")
	full_profile.coins = 25
	for c: Dictionary in catalog:
		full_profile.collectibles_owned.append(int(c.get("id", 0)))
	var full_res: Dictionary = PackShopService.open_pack(full_profile, catalog, 888)
	var expected_refund: int = PackShopService.CARDS_PER_PACK * PackShopService.DUPLICATE_REFUND_COINS
	var full_ok: bool = bool(full_res.get("ok", false)) and int(full_res.get("refund_coins", 0)) == expected_refund
	full_ok = full_ok and full_profile.coins == (25 - PackShopService.PACK_COST_COINS + expected_refund)

	record.call("PackShopService gestiona fondos insuficientes, compra normal y reembolso de repetidas", poor_ok and buy_ok and full_ok)

	# 3. Union monotonica en PersistenceService
	var ps_script: GDScript = load("res://core/autoloads/persistence_service.gd") as GDScript
	var ps: Node = ps_script.new()
	var mono_id: String = "_smoke_meta_mono"
	var mono_path: String = str(ps.call("get_profile_path", mono_id))
	var p1: PlayerProfile = PlayerProfile.create_default(mono_id, "Mono")
	p1.collectibles_owned = [1, 2, 3, 4]
	p1.achievements_owned = [1, 4]
	ps.call("save_profile", p1)
	var p2: PlayerProfile = PlayerProfile.create_default(mono_id, "Mono")
	p2.collectibles_owned = [2]
	p2.achievements_owned = [3]
	ps.call("save_profile", p2)
	var p_reloaded: PlayerProfile = ps.call("load_profile", mono_id, "Mono") as PlayerProfile
	var abs_mono: String = ProjectSettings.globalize_path(mono_path)
	if FileAccess.file_exists(mono_path):
		DirAccess.remove_absolute(abs_mono)
	if FileAccess.file_exists(mono_path + ".bak"):
		DirAccess.remove_absolute(abs_mono + ".bak")
	ps.free()
	var mono_ok: bool = p_reloaded.collectibles_owned == [1, 2, 3, 4] and p_reloaded.achievements_owned == [1, 3, 4]
	record.call("PersistenceService mantiene union monotonica en album y logros", mono_ok)

	# 4. AchievementService: eventos y metas sin duplicados
	var ap: PlayerProfile = PlayerProfile.create_default("_smoke_ach", "Ach")
	ap.coins = 105
	ap.collectibles_owned = [1, 2, 3, 4, 5, 6]
	var unlocked_1: Array[int] = AchievementService.evaluate_unlocks(ap, 24, {"event": "exam_passed", "perfect": true})
	var ach_svc_ok: bool = unlocked_1.has(1) and unlocked_1.has(2) and unlocked_1.has(5) and unlocked_1.has(8)
	ap.achievements_owned.append_array(unlocked_1)
	var unlocked_2: Array[int] = AchievementService.evaluate_unlocks(ap, 24, {"event": "exam_passed", "perfect": true})
	ach_svc_ok = ach_svc_ok and unlocked_2.is_empty()
	record.call("AchievementService evalua eventos/metas sin duplicar logros ya obtenidos", ach_svc_ok)

	# 5. Instanciar las 4 escenas de Fase 6 + MOUSE_FILTER_IGNORE + lazy loading real en AlbumScene
	var scene_paths: Array[String] = [
		"res://features/album/album_scene.tscn",
		"res://features/album/pack_opening_modal.tscn",
		"res://features/achievements/achievements_panel.tscn",
		"res://features/achievements/achievement_toast.tscn",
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
		_check_button_children(inst, spath.get_file(), bad_nodes)
		inst.free()
	record.call("Las 4 escenas de Fase 6 cargan limpias y cumplen MOUSE_FILTER_IGNORE", all_loaded and bad_nodes.is_empty(), ", ".join(bad_nodes))

	# Verificar lazy loading real en AlbumScene (max 6 texturas cargadas por pagina)
	var album_packed: PackedScene = load("res://features/album/album_scene.tscn") as PackedScene
	var lazy_ok: bool = false
	if album_packed != null:
		var album_inst: Node = album_packed.instantiate()
		if album_inst != null:
			var lp: PlayerProfile = PlayerProfile.create_default("_smoke_lazy", "Lazy")
			lp.collectibles_owned = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]
			var grid_node: Node = album_inst.get_node("Margin/Layout/AlbumContent/CardsGrid")
			album_inst.set("cards_grid", grid_node)
			album_inst.call("render_for_profile", lp, 0)
			var count_p0: int = int(album_inst.call("get_loaded_texture_count"))
			album_inst.call("render_for_profile", lp, 1)
			var count_p1: int = int(album_inst.call("get_loaded_texture_count"))
			album_inst.call("release_all_textures")
			var count_after: int = int(album_inst.call("get_loaded_texture_count"))
			lazy_ok = count_p0 == 6 and count_p1 == 6 and count_after == 0
			album_inst.free()
	record.call("AlbumScene aplica lazy loading (6 en pag 0, 6 en pag 1, 0 tras liberar)", lazy_ok)

	return {"passed": int(stats["passed"]), "failed": int(stats["failed"]), "details": details}


static func _check_button_children(node: Node, scene_label: String, bad_nodes: Array[String]) -> void:
	if node is BaseButton:
		for child: Node in node.get_children():
			if child is Label or child is TextureRect or child is RichTextLabel:
				if (child as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
					bad_nodes.append("%s:%s" % [scene_label, child.name])
	for child: Node in node.get_children():
		_check_button_children(child, scene_label, bad_nodes)
