class_name TestPhase8E2E
extends RefCounted

## Suite End-to-End de Fase 8: partida completa offline, SFX, export_presets y auditoria global .tscn.

const EXPECTED_SFX: Array[String] = [
	"res://assets/audio/sfx/sfx_click.wav",
	"res://assets/audio/sfx/sfx_dice_roll.wav",
	"res://assets/audio/sfx/sfx_correct.wav",
	"res://assets/audio/sfx/sfx_wrong.wav",
	"res://assets/audio/sfx/sfx_achievement.wav",
	"res://assets/audio/sfx/sfx_pack_open.wav",
]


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

	# 1. Partida End-to-End offline completa
	var e2e_ok: bool = _run_full_offline_journey()
	record.call("Partida E2E offline completa (prerrequisitos, tablero, atajo, reanudacion, examen, sobre, CSV)", e2e_ok)

	# 2. SFX originales presentes
	var missing_sfx: Array[String] = []
	for sfx_path: String in EXPECTED_SFX:
		if not FileAccess.file_exists(sfx_path):
			missing_sfx.append(sfx_path.get_file())
	record.call("Los 6 efectos de sonido WAV originales existen en assets/audio/sfx/", missing_sfx.is_empty(), ", ".join(missing_sfx))

	# 3. export_presets.cfg valido y con exclusiones de seguridad
	var ep_ok: bool = false
	var ep_msg: String = ""
	if FileAccess.file_exists("res://export_presets.cfg"):
		var f: FileAccess = FileAccess.open("res://export_presets.cfg", FileAccess.READ)
		if f != null:
			var cfg_txt: String = f.get_as_text()
			f.close()
			ep_ok = cfg_txt.contains("Windows Desktop") and cfg_txt.contains("Linux") and cfg_txt.contains("Web")
			ep_ok = ep_ok and cfg_txt.contains(".env") and cfg_txt.contains("steam_appid.txt")
			ep_ok = ep_ok and cfg_txt.contains("build/windows/numera.exe")
			if not ep_ok:
				ep_msg = "Faltan presets o filtros de exclusion"
	else:
		ep_msg = "No existe res://export_presets.cfg"
	record.call("export_presets.cfg incluye Windows/Linux/Web y excluye .env y steam_appid.txt", ep_ok, ep_msg)

	# 4. Auditoria global de TODAS las escenas .tscn bajo res://features/ y res://ui/
	var tscn_files: Array[String] = []
	_collect_tscn("res://features", tscn_files)
	_collect_tscn("res://ui", tscn_files)
	var bad_scenes: Array[String] = []
	var bad_buttons: Array[String] = []
	for spath: String in tscn_files:
		var packed: PackedScene = load(spath) as PackedScene
		if packed == null:
			bad_scenes.append("No cargo: " + spath)
			continue
		var inst: Node = packed.instantiate()
		if inst == null:
			bad_scenes.append("No instancio: " + spath)
			continue
		_check_button_children(inst, spath.get_file(), bad_buttons)
		inst.free()
	record.call(
		"Auditoria global de %d escenas .tscn sin errores ni bloqueos de clic en botones" % tscn_files.size(),
		tscn_files.size() >= 15 and bad_scenes.is_empty() and bad_buttons.is_empty(),
		", ".join(bad_scenes) + (" | " if not bad_scenes.is_empty() and not bad_buttons.is_empty() else "") + ", ".join(bad_buttons)
	)

	return {"passed": int(stats["passed"]), "failed": int(stats["failed"]), "details": details}


static func _run_full_offline_journey() -> bool:
	var ps_script: GDScript = load("res://core/autoloads/persistence_service.gd") as GDScript
	var ps: Node = ps_script.new()
	var pid: String = "_smoke_e2e_hero"
	var prof_path: String = str(ps.call("get_profile_path", pid))

	var ok: bool = true
	var prof: PlayerProfile = PlayerProfile.create_default(pid, "Heroe E2E")
	prof.active_band_id = "band_4"
	prof.active_topic_id = "division"
	prof.practice_mode = "acumulativo"

	# Paso A: cargar catalogo y band_4, verificar cola de prerrequisitos
	var raw_bands: Variant = JsonStorageService.load_json_variant("res://data/curriculum/bands.json")
	var band_4: BandDefinition = null
	if raw_bands is Dictionary:
		var b_arr: Variant = (raw_bands as Dictionary).get("bands", [])
		if b_arr is Array:
			for entry: Variant in (b_arr as Array):
				if entry is Dictionary and str((entry as Dictionary).get("band_id", "")) == "band_4":
					band_4 = BandDefinition.from_dict(entry as Dictionary)
	var b4_pool: Array[QuestionData] = []
	var raw_b4: Variant = JsonStorageService.load_json_variant("res://data/curriculum/bands/band_4/questions.json")
	if raw_b4 is Array:
		for qd: Variant in (raw_b4 as Array):
			if qd is Dictionary:
				b4_pool.append(QuestionData.from_dict(qd as Dictionary))
	if band_4 == null or b4_pool.is_empty():
		ps.free()
		return false

	var queue: Array[QuestionData] = PrerequisiteValidator.build_diagnostic_queue(band_4, "division", [], b4_pool)
	ok = ok and queue.size() == 3
	for q: QuestionData in queue:
		prof.mark_topic_unlocked("band_4", q.topic_id)
		prof.append_attempt(AttemptRecord.create(q.topic_id, q.id, "band_4", q.difficulty, true, 3.2, "diagnostic"))

	# Paso B: tablero 2.5D y parada obligatoria en casilla 12 (bifurcacion)
	var board: BoardDefinition = BoardLogicService.load_board_definition()
	if board == null:
		ps.free()
		return false
	var target_branch: int = BoardLogicService.calculate_target_tile(10, 5, false, board)
	ok = ok and target_branch == 12
	prof.previous_tile = 10
	prof.current_tile = 12
	prof.took_shortcut = true
	prof.coins += BoardLogicService.NORMAL_REWARD_COINS
	var branch_achs: Array[int] = AchievementService.evaluate_unlocks(prof, 24, {"event": "shortcut_unlocked"})
	ok = ok and branch_achs.has(3)
	for aid: int in branch_achs:
		ps.call("unlock_achievement", prof, aid)

	# Paso C: simular cierre y reapertura a mitad de partida
	prof.current_tile = 18
	prof.pending_challenge = true
	ps.call("save_profile", prof)
	var reloaded: PlayerProfile = ps.call("load_profile", pid, "Heroe E2E") as PlayerProfile
	ok = ok and reloaded.current_tile == 18 and reloaded.took_shortcut and reloaded.pending_challenge and reloaded.achievements_owned.has(3)

	# Paso D: Examen Final reprobado (3/5) y luego perfecto (5/5)
	var exam_fail: Dictionary = BoardLogicService.evaluate_final_exam(3, 5)
	var exam_win: Dictionary = BoardLogicService.evaluate_final_exam(5, 5)
	ok = ok and not bool(exam_fail.get("passed", true)) and bool(exam_win.get("passed", false))
	reloaded.coins += int(exam_win.get("reward_coins", 0))
	reloaded.current_tile = 0
	reloaded.took_shortcut = false
	reloaded.pending_challenge = false
	var exam_achs: Array[int] = AchievementService.evaluate_unlocks(reloaded, 24, {"event": "exam_passed", "perfect": true})
	ok = ok and exam_achs.has(1) and exam_achs.has(2)
	for aid: int in exam_achs:
		ps.call("unlock_achievement", reloaded, aid)

	# Paso E: compra de sobre + union monotonica
	var catalog: Array[Dictionary] = MetagameCatalogService.load_collectibles()
	var coins_before_pack: int = reloaded.coins
	var pack_res: Dictionary = PackShopService.open_pack(reloaded, catalog, 2026)
	ok = ok and bool(pack_res.get("ok", false))
	var new_ids: Array = pack_res.get("new_ids", []) as Array
	ps.call("add_collectibles", reloaded, new_ids)
	var pack_achs: Array[int] = AchievementService.evaluate_unlocks(reloaded, catalog.size(), {"event": "pack_opened"})
	ok = ok and pack_achs.has(4)
	ok = ok and reloaded.coins == (coins_before_pack - PackShopService.PACK_COST_COINS + int(pack_res.get("refund_coins", 0)))
	for aid: int in pack_achs:
		ps.call("unlock_achievement", reloaded, aid)

	# Paso F: analitica y CSV
	var report: Dictionary = AnalyticsService.build_profile_report(reloaded, band_4.get_topic_labels_map(), "band_4")
	var csv_str: String = AnalyticsService.export_report_csv(reloaded, report)
	ok = ok and int(report.get("total_attempts", 0)) == 3 and csv_str.contains("Heroe E2E")

	# Limpieza de perfil temporal
	var abs_p: String = ProjectSettings.globalize_path(prof_path)
	if FileAccess.file_exists(prof_path):
		DirAccess.remove_absolute(abs_p)
	if FileAccess.file_exists(prof_path + ".bak"):
		DirAccess.remove_absolute(abs_p + ".bak")
	ps.free()
	return ok


static func _collect_tscn(dir_path: String, out_files: Array[String]) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var name: String = dir.get_next()
	while not name.is_empty():
		var full: String = dir_path.path_join(name)
		if dir.current_is_dir():
			if not name.begins_with("."):
				_collect_tscn(full, out_files)
		elif name.ends_with(".tscn"):
			out_files.append(full)
		name = dir.get_next()
	dir.list_dir_end()


static func _check_button_children(node: Node, scene_label: String, bad_nodes: Array[String]) -> void:
	if node is BaseButton:
		for child: Node in node.get_children():
			if child is Label or child is TextureRect or child is RichTextLabel:
				if (child as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
					bad_nodes.append("%s:%s" % [scene_label, child.name])
	for child: Node in node.get_children():
		_check_button_children(child, scene_label, bad_nodes)
