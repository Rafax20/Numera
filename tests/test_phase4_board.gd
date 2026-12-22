class_name TestPhase4Board
extends RefCounted

## Pruebas automatizadas de Fase 4: tablero data-driven, reglas, estado y escenas 2.5D.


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

	# 1. Validar world_01_dino_valley.json
	var board: BoardDefinition = BoardLogicService.load_board_definition("res://data/boards/world_01_dino_valley.json")
	var json_ok: bool = board != null and board.board_id == "world_01_dino_valley"
	json_ok = json_ok and board.total_tiles == 29 and board.branch_tile == 12 and board.shortcut_total_tiles == 24
	json_ok = json_ok and board.main_path.size() == 29 and board.shortcut_path.size() == 13
	var ratios_asc: bool = true
	if board != null:
		var prev_r: float = -1.0
		for t: Dictionary in board.main_path:
			var r: float = float(t.get("ratio", -1.0))
			if r <= prev_r:
				ratios_asc = false
			prev_r = r
		var prev_sr: float = -1.0
		for st: Dictionary in board.shortcut_path:
			var sr: float = float(st.get("ratio", -1.0))
			if sr <= prev_sr:
				ratios_asc = false
			prev_sr = sr
	var ends_ok: bool = false
	if board != null:
		var main_branch: Dictionary = board.get_tile(12, false)
		var main_end: Dictionary = board.get_tile(29, false)
		var short_end: Dictionary = board.get_tile(24, true)
		ends_ok = str(main_branch.get("type", "")) == "branch"
		ends_ok = ends_ok and str(main_end.get("type", "")) == "final_exam"
		ends_ok = ends_ok and str(short_end.get("type", "")) == "final_exam"
	record.call("world_01_dino_valley.json valido con 29 casillas, atajo 12..24 y ratios crecientes", json_ok and ratios_asc and ends_ok)

	# 2. BoardLogicService.calculate_target_tile (incluye parada obligatoria en casilla 12)
	var stop_at_branch: int = BoardLogicService.calculate_target_tile(10, 5, false, board)
	var normal_move: int = BoardLogicService.calculate_target_tile(3, 4, false, board)
	var clamp_main: int = BoardLogicService.calculate_target_tile(27, 6, false, board)
	var clamp_short: int = BoardLogicService.calculate_target_tile(22, 5, true, board)
	record.call(
		"calculate_target_tile aplica parada obligatoria en 12 y limites de ruta",
		stop_at_branch == 12 and normal_move == 7 and clamp_main == 29 and clamp_short == 24,
		"stop=%d normal=%d main=%d short=%d" % [stop_at_branch, normal_move, clamp_main, clamp_short]
	)

	# 3. BoardLogicService.resolve_minigame_id fallback lab_builder (band_1 vs band_4)
	var lab_tile: Dictionary = {"minigames": ["lab_builder"]}
	var band_1: BandDefinition = BandDefinition.from_dict({
		"band_id": "band_1",
		"topics": [{"topic_id": "suma"}, {"topic_id": "resta"}],
	})
	var band_4: BandDefinition = BandDefinition.from_dict({
		"band_id": "band_4",
		"topics": [{"topic_id": "suma"}, {"topic_id": "regla_de_tres"}],
	})
	var res_b1: String = BoardLogicService.resolve_minigame_id(lab_tile, band_1, board)
	var res_b4: String = BoardLogicService.resolve_minigame_id(lab_tile, band_4, board)
	record.call(
		"resolve_minigame_id sustituye lab_builder en band_1 y lo conserva en band_4",
		res_b1 == "circuit_match" and res_b4 == "lab_builder",
		"b1=%s b4=%s" % [res_b1, res_b4]
	)

	# 4. BoardLogicService.evaluate_final_exam (5/5, 4/5, 3/5)
	var e5: Dictionary = BoardLogicService.evaluate_final_exam(5, 5)
	var e4: Dictionary = BoardLogicService.evaluate_final_exam(4, 5)
	var e3: Dictionary = BoardLogicService.evaluate_final_exam(3, 5)
	var exam_ok: bool = bool(e5.get("passed", false)) and bool(e5.get("perfect", false)) and int(e5.get("reward_coins", 0)) == 40
	exam_ok = exam_ok and bool(e4.get("passed", false)) and not bool(e4.get("perfect", true)) and int(e4.get("reward_coins", 0)) == 30
	exam_ok = exam_ok and not bool(e3.get("passed", true)) and int(e3.get("reward_coins", -1)) == 0
	record.call("evaluate_final_exam evalua 5/5 (+40), 4/5 (+30) y 3/5 (reprobado)", exam_ok)

	# 5. BoardPlayerState <-> PlayerProfile round-trip (incluye exam_correct / exam_answered)
	var prof: PlayerProfile = PlayerProfile.create_default("dino_tester", "Dino Tester")
	prof.current_tile = 14
	prof.previous_tile = 12
	prof.took_shortcut = true
	prof.pending_challenge = true
	prof.in_final_exam = false
	prof.exam_correct = 2
	prof.exam_answered = 3
	prof.coins = 55
	var bstate: BoardPlayerState = BoardPlayerState.from_profile(prof)
	bstate.current_tile = 18
	bstate.exam_correct = 4
	bstate.exam_answered = 5
	bstate.apply_to_profile(prof)
	var serialized: Dictionary = prof.to_dict()
	var reloaded: PlayerProfile = PlayerProfile.from_dict(serialized)
	var rt_ok: bool = reloaded.current_tile == 18 and reloaded.took_shortcut and reloaded.exam_correct == 4 and reloaded.exam_answered == 5 and reloaded.coins == 55
	record.call("BoardPlayerState y PlayerProfile conservan progreso de tablero y examen", rt_ok)

	# 6. Carga e instanciacion de las 5 escenas de Fase 4 + MOUSE_FILTER_IGNORE
	var scene_paths: Array[String] = [
		"res://features/board/board_25d.tscn",
		"res://features/board/dice_3d.tscn",
		"res://features/board/challenge_panel.tscn",
		"res://features/board/exam_summary_modal.tscn",
		"res://features/board/board_tutorial_overlay.tscn",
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
	record.call("Las 5 escenas de Fase 4 cargan e instancian limpias", all_loaded, ", ".join(bad_nodes))
	record.call("Hijos Label/TextureRect/RichTextLabel de botones en Fase 4 usan MOUSE_FILTER_IGNORE", bad_nodes.is_empty(), ", ".join(bad_nodes))

	return {"passed": int(stats["passed"]), "failed": int(stats["failed"]), "details": details}


static func _check_button_children(node: Node, scene_path: String, bad_nodes: Array[String]) -> void:
	if node is BaseButton:
		for child: Node in node.get_children():
			if (child is Label or child is TextureRect or child is RichTextLabel):
				if (child as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
					bad_nodes.append("%s:%s" % [scene_path.get_file(), child.name])
	for child: Node in node.get_children():
		_check_button_children(child, scene_path, bad_nodes)
