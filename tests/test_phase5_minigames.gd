class_name TestPhase5Minigames
extends RefCounted

## Pruebas automatizadas de Fase 5: MinigameBase, MinigameRegistry y los 7 minijuegos.

const EXPECTED_IDS: Array[String] = [
	"arcade_targets",
	"balance_scale",
	"circuit_match",
	"conveyor_sort",
	"explorer_hunt",
	"lab_builder",
	"cockpit_choice",
]

const FORBIDDEN_PATTERNS: Array[String] = [
	"PersistenceService",
	"SessionManager",
	"AdaptiveEngine",
	"FileAccess",
	"HTTPRequest",
	"get_parent().get_parent(",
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

	# 1. MinigameRegistry contiene los 7 IDs oficiales
	var reg_ids: Array[String] = MinigameRegistry.list_ids()
	var ids_ok: bool = reg_ids.size() == EXPECTED_IDS.size()
	for eid: String in EXPECTED_IDS:
		if not reg_ids.has(eid) or not MinigameRegistry.has_minigame(eid):
			ids_ok = false
	record.call("MinigameRegistry registra exactamente los 7 IDs oficiales", ids_ok, ", ".join(reg_ids))

	# 2. Carga de escenas base y chequeo MOUSE_FILTER_IGNORE
	var base_paths: Array[String] = [
		"res://features/minigames/_base/minigame_hud.tscn",
		"res://features/minigames/_base/instruction_banner.tscn",
		"res://features/minigames/_base/scratchpad.tscn",
	]
	var bad_base: Array[String] = []
	var base_ok: bool = true
	for bpath: String in base_paths:
		var bp: PackedScene = load(bpath) as PackedScene
		if bp == null:
			base_ok = false
			bad_base.append("No cargo: " + bpath)
			continue
		var bi: Node = bp.instantiate()
		if bi == null:
			base_ok = false
			bad_base.append("No instancio: " + bpath)
			continue
		_check_button_children(bi, bpath, bad_base)
		bi.free()
	record.call("Las 3 escenas base de minijuegos cargan limpias y cumplen MOUSE_FILTER_IGNORE", base_ok and bad_base.is_empty(), ", ".join(bad_base))

	# 3. Cargar preguntas reales de band_4 para pruebas de contrato
	var raw_b4: Variant = JsonStorageService.load_json_variant("res://data/curriculum/bands/band_4/questions.json")
	var math_qs: Array[QuestionData] = []
	var r3_qs: Array[QuestionData] = []
	if raw_b4 is Array:
		for item: Variant in (raw_b4 as Array):
			if item is Dictionary:
				var q: QuestionData = QuestionData.from_dict(item as Dictionary)
				if q.topic_id == "regla_de_tres":
					r3_qs.append(q)
				elif math_qs.size() < 6:
					math_qs.append(q)

	# 4. Instanciar los 7 minijuegos, validar herencia MinigameBase, contrato y senal
	var bad_mg: Array[String] = []
	var bad_btn: Array[String] = []
	var all_contract_ok: bool = true

	for mg_id: String in EXPECTED_IDS:
		var inst: MinigameBase = MinigameRegistry.instantiate_minigame(mg_id)
		if inst == null:
			all_contract_ok = false
			bad_mg.append(mg_id + ": no hereda o no carga")
			continue
		_check_button_children(inst, mg_id, bad_btn)

		var cfg: Dictionary = MinigameRegistry.get_config(mg_id)
		var ctx: MinigameContext = MinigameContext.new()
		ctx.minigame_id = mg_id
		ctx.level_band = "band_4"
		ctx.difficulty = 1
		ctx.target_hits = int(cfg.get("target_hits", 2))
		ctx.max_lives = int(cfg.get("max_lives", 2))
		ctx.match_seed = 4242
		ctx.player_id = "tester_p1"
		ctx.questions = r3_qs.duplicate() if (mg_id == "lab_builder" and not r3_qs.is_empty()) else math_qs.duplicate()

		var capture: Dictionary = {"emitted": false, "res": null}
		inst.minigame_finished.connect(func(r: MinigameResult) -> void:
			capture["emitted"] = true
			capture["res"] = r
		)
		inst.setup(ctx)
		inst.start_minigame()
		inst._finish_minigame(inst._build_result(true))

		var emitted: bool = bool(capture.get("emitted", false))
		var res: MinigameResult = capture.get("res", null) as MinigameResult
		var fields_ok: bool = res != null and res.minigame_id == mg_id and res.match_seed == 4242 and res.player_id == "tester_p1" and res.won
		if not emitted or not fields_ok:
			all_contract_ok = false
			bad_mg.append(mg_id + ": contrato invalido")
		inst.free()

	record.call("Los 7 minijuegos heredan de MinigameBase y cumplen setup/start/signal", all_contract_ok, ", ".join(bad_mg))
	record.call("Hijos Label/TextureRect/RichTextLabel de botones en los 7 minijuegos usan MOUSE_FILTER_IGNORE", bad_btn.is_empty(), ", ".join(bad_btn))

	# 5. Auditoria estatica de aislamiento en features/minigames/
	var violations: Array[String] = []
	_scan_dir_forbidden("res://features/minigames", violations)
	record.call("Scripts de features/minigames/ respetan aislamiento (sin autoloads de estado, archivos ni red)", violations.is_empty(), ", ".join(violations))

	return {"passed": int(stats["passed"]), "failed": int(stats["failed"]), "details": details}


static func _check_button_children(node: Node, scene_label: String, bad_nodes: Array[String]) -> void:
	if node is BaseButton:
		for child: Node in node.get_children():
			if child is Label or child is TextureRect or child is RichTextLabel:
				if (child as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
					bad_nodes.append("%s:%s" % [scene_label, child.name])
	for child: Node in node.get_children():
		_check_button_children(child, scene_label, bad_nodes)


static func _scan_dir_forbidden(dir_path: String, violations: Array[String]) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var name: String = dir.get_next()
	while not name.is_empty():
		var full: String = dir_path.path_join(name)
		if dir.current_is_dir():
			if not name.begins_with("."):
				_scan_dir_forbidden(full, violations)
		elif name.ends_with(".gd"):
			var f: FileAccess = FileAccess.open(full, FileAccess.READ)
			if f != null:
				var content: String = f.get_as_text()
				f.close()
				for pat: String in FORBIDDEN_PATTERNS:
					if content.contains(pat):
						violations.append("%s->%s" % [name, pat])
		name = dir.get_next()
	dir.list_dir_end()
