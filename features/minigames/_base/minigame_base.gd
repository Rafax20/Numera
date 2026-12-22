class_name MinigameBase
extends Control

## Contrato base unico para los 7 minijuegos de Numera.
## Prohibido acceder a archivos, red, monedas, logros o tablero desde aqui.

signal minigame_finished(result: MinigameResult)

var _context: MinigameContext = null
var _hits: int = 0
var _mistakes: int = 0
var _lives: int = 3
var _target_hits: int = 3
var _max_lives: int = 3
var _attempts: Array[AttemptRecord] = []
var _started_msec: int = 0
var _question_started_msec: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _is_finished: bool = false


func setup(context: MinigameContext) -> void:
	_context = context
	_hits = 0
	_mistakes = 0
	_attempts = []
	_is_finished = false
	if context != null:
		_target_hits = maxi(1, context.target_hits)
		_max_lives = maxi(1, context.max_lives)
		if context.match_seed != 0:
			_rng.seed = context.match_seed
		else:
			_rng.randomize()
	else:
		_target_hits = 1
		_max_lives = 1
		_rng.randomize()
	_lives = _max_lives
	_on_setup(context)


func start_minigame() -> void:
	visible = true
	_is_finished = false
	_started_msec = Time.get_ticks_msec()
	_begin_question_timer()
	_on_start()


func _on_setup(_ctx: MinigameContext) -> void:
	push_error("MinigameBase: implementar _on_setup() en el minijuego hijo.")


func _on_start() -> void:
	push_error("MinigameBase: implementar _on_start() en el minijuego hijo.")


func _begin_question_timer() -> void:
	_question_started_msec = Time.get_ticks_msec()


func _get_question_elapsed_sec() -> float:
	if _question_started_msec <= 0:
		return 0.1
	return maxf(0.1, float(Time.get_ticks_msec() - _question_started_msec) / 1000.0)


func _record_attempt(q: QuestionData, is_correct: bool) -> AttemptRecord:
	var elapsed: float = _get_question_elapsed_sec()
	var topic_id: String = q.topic_id if q != null else ""
	var q_id: String = q.id if q != null else ""
	var diff: int = q.difficulty if q != null else (_context.difficulty if _context != null else 0)
	var level_band: String = _context.level_band if _context != null else (q.level_band if q != null else "band_1")
	var mg_id: String = _context.minigame_id if _context != null else ""

	var rec: AttemptRecord = AttemptRecord.create(
		topic_id,
		q_id,
		level_band,
		diff,
		is_correct,
		elapsed,
		mg_id
	)
	_attempts.append(rec)
	if is_correct:
		_hits += 1
	else:
		_mistakes += 1
		_lives = maxi(0, _lives - 1)
	return rec


func _get_shuffled_options(q: QuestionData) -> Array[String]:
	var options: Array[String] = []
	if q == null:
		return options
	var correct_text: String = q.get_correct_answer_text()
	if not correct_text.is_empty():
		options.append(correct_text)
	for raw_d: Variant in q.distractors:
		var dt: String = str(raw_d).strip_edges()
		if not dt.is_empty() and not options.has(dt):
			options.append(dt)
	_shuffle_strings_deterministic(options)
	return options


func _shuffle_strings_deterministic(items: Array[String]) -> void:
	for i: int in range(items.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp: String = items[i]
		items[i] = items[j]
		items[j] = tmp


func _get_questions_list() -> Array[QuestionData]:
	var list: Array[QuestionData] = []
	if _context == null:
		return list
	for q: QuestionData in _context.questions:
		if q != null:
			list.append(q)
	return list


func _build_result(won: bool) -> MinigameResult:
	var res: MinigameResult = MinigameResult.new()
	res.minigame_id = _context.minigame_id if _context != null else ""
	res.won = won
	res.hits = _hits
	res.mistakes = _mistakes
	res.elapsed_sec = maxf(0.1, float(Time.get_ticks_msec() - _started_msec) / 1000.0) if _started_msec > 0 else 0.1
	res.attempts = _attempts.duplicate()
	res.match_seed = _context.match_seed if _context != null else 0
	res.player_id = _context.player_id if _context != null else "default"
	return res


func _finish_minigame(result: MinigameResult) -> void:
	if _is_finished:
		return
	_is_finished = true
	visible = false
	minigame_finished.emit(result)
