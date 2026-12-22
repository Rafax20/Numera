class_name BoardLogicService
extends RefCounted

## Logica pura y testeable de reglas del tablero 2.5D y del examen final.

const DEFAULT_BOARD_PATH: String = "res://data/boards/world_01_dino_valley.json"
const EXAM_TOTAL_QUESTIONS: int = 5
const EXAM_PASS_SCORE: int = 4
const NORMAL_REWARD_COINS: int = 5
const WIN_REWARD_COINS: int = 30
const PERFECT_BONUS_COINS: int = 10
const BOARD_CLEAR_ACHIEVEMENT_ID: int = 1


static func load_board_definition(path: String = DEFAULT_BOARD_PATH) -> BoardDefinition:
	if not FileAccess.file_exists(path):
		push_warning("BoardLogicService: Archivo de tablero no encontrado: %s" % path)
		return null
	var raw_data: Variant = JsonStorageService.load_json_variant(path)
	if not (raw_data is Dictionary):
		push_warning("BoardLogicService: Formato invalido de tablero en %s" % path)
		return null
	var board: BoardDefinition = BoardDefinition.from_dict(raw_data as Dictionary)
	if board.board_id.is_empty():
		return null
	return board


static func calculate_target_tile(
	current_tile: int,
	dice_value: int,
	use_shortcut: bool,
	board: BoardDefinition
) -> int:
	if board == null:
		return maxi(0, current_tile + maxi(0, dice_value))
	var start: int = maxi(0, current_tile)
	var steps: int = maxi(0, dice_value)
	var raw_target: int = start + steps
	var max_tile: int = board.get_max_tile(use_shortcut)

	# Parada obligatoria en la casilla de bifurcacion si aun no se ha cruzado.
	if board.branch_tile > 0 and start < board.branch_tile and raw_target >= board.branch_tile:
		return board.branch_tile

	return clampi(raw_target, 0, max_tile)


static func resolve_minigame_id(
	tile_data: Dictionary,
	band: BandDefinition,
	board: BoardDefinition
) -> String:
	var raw_minigames: Variant = tile_data.get("minigames", [])
	var chosen_id: String = ""
	if raw_minigames is Array and not (raw_minigames as Array).is_empty():
		chosen_id = str((raw_minigames as Array)[0]).strip_edges()
	if chosen_id.is_empty():
		return ""

	if chosen_id == "lab_builder" and board != null:
		var rules: Dictionary = board.fallback_rules
		var required_topic: String = str(rules.get("requires_topic_for_lab", "")).strip_edges().to_lower()
		var fallback_id: String = str(rules.get("lab_fallback_minigame", "circuit_match")).strip_edges()
		if not required_topic.is_empty() and (band == null or not band.has_topic(required_topic)):
			return fallback_id

	return chosen_id


static func compute_rollback_tile(current_tile: int, previous_tile: int, last_dice: int) -> int:
	if previous_tile >= 0 and previous_tile < current_tile:
		return previous_tile
	return maxi(0, current_tile - maxi(1, last_dice))


static func evaluate_final_exam(
	correct_count: int,
	total_questions: int = EXAM_TOTAL_QUESTIONS
) -> Dictionary:
	var safe_total: int = maxi(1, total_questions)
	var safe_correct: int = clampi(correct_count, 0, safe_total)
	var passed: bool = safe_correct >= EXAM_PASS_SCORE
	var perfect: bool = passed and safe_correct == safe_total
	var reward_coins: int = 0
	if passed:
		reward_coins = WIN_REWARD_COINS + (PERFECT_BONUS_COINS if perfect else 0)
	return {
		"passed": passed,
		"perfect": perfect,
		"reward_coins": reward_coins,
		"achievement_id": BOARD_CLEAR_ACHIEVEMENT_ID if passed else 0,
	}


static func get_tile_ratio(tile_index: int, use_shortcut: bool, board: BoardDefinition) -> float:
	if board == null or tile_index <= 0:
		return 0.0
	var tile: Dictionary = board.get_tile(tile_index, use_shortcut)
	if not tile.is_empty():
		return clampf(float(tile.get("ratio", 0.0)), 0.0, 1.0)
	var max_tile: int = maxi(1, board.get_max_tile(use_shortcut))
	return clampf(float(tile_index) / float(max_tile), 0.0, 1.0)


static func get_difficulty_label(difficulty: int) -> String:
	match clampi(difficulty, 0, 2):
		0:
			return "Facil"
		1:
			return "Media"
		2:
			return "Dificil"
		_:
			return "Facil"
