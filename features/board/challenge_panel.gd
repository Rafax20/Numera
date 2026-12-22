class_name ChallengePanel
extends Control

## Panel de reto matematico reutilizable para casillas normales, bifurcacion y examen final.

signal challenge_finished(result: MinigameResult)

const COLOR_CORRECT: Color = Color(0.45, 0.92, 0.65, 1.0)
const COLOR_WRONG: Color = Color(0.98, 0.48, 0.44, 1.0)
const COLOR_HINT: Color = Color(0.96, 0.82, 0.42, 1.0)

@onready var title_label: Label = $Center/Card/VBox/HeaderRow/TitleLabel
@onready var difficulty_label: Label = $Center/Card/VBox/HeaderRow/DifficultyLabel
@onready var subtitle_label: Label = $Center/Card/VBox/SubtitleLabel
@onready var progress_label: Label = $Center/Card/VBox/ProgressLabel
@onready var prompt_label: Label = $Center/Card/VBox/PromptBox/PromptLabel
@onready var options_grid: GridContainer = $Center/Card/VBox/OptionsGrid
@onready var hint_button: Button = $Center/Card/VBox/ActionRow/HintButton
@onready var hint_label: Label = $Center/Card/VBox/HintLabel
@onready var feedback_label: Label = $Center/Card/VBox/FeedbackLabel
@onready var continue_button: Button = $Center/Card/VBox/ActionRow/ContinueButton

var _context: MinigameContext = null
var _questions: Array[QuestionData] = []
var _current_index: int = 0
var _hits: int = 0
var _mistakes: int = 0
var _attempts: Array[AttemptRecord] = []
var _history: Array[Dictionary] = []
var _question_start_msec: int = 0
var _challenge_start_msec: int = 0
var _answered_current: bool = false
var _option_buttons: Array[Button] = []


func _ready() -> void:
	visible = false
	_cache_option_buttons()
	if hint_button != null:
		hint_button.pressed.connect(_on_hint_pressed)
	if continue_button != null:
		continue_button.pressed.connect(_on_continue_pressed)


func _cache_option_buttons() -> void:
	_option_buttons.clear()
	if options_grid == null:
		return
	for child: Node in options_grid.get_children():
		if child is Button:
			var btn: Button = child as Button
			_option_buttons.append(btn)
			var idx: int = _option_buttons.size() - 1
			if not btn.pressed.is_connected(_on_option_pressed.bind(idx)):
				btn.pressed.connect(_on_option_pressed.bind(idx))


func get_last_history() -> Array[Dictionary]:
	return _history.duplicate(true)


func start_challenge(
	context: MinigameContext,
	title_text: String,
	subtitle_text: String = ""
) -> void:
	_context = context
	_questions = []
	if context != null:
		for q: QuestionData in context.questions:
			if q != null:
				_questions.append(q)
	_current_index = 0
	_hits = 0
	_mistakes = 0
	_attempts = []
	_history = []
	_answered_current = false
	_challenge_start_msec = Time.get_ticks_msec()

	if title_label != null:
		title_label.text = title_text
	if subtitle_label != null:
		subtitle_label.text = subtitle_text
		subtitle_label.visible = not subtitle_text.is_empty()
	if difficulty_label != null:
		var diff: int = context.difficulty if context != null else 0
		difficulty_label.text = "Dificultad: %s" % BoardLogicService.get_difficulty_label(diff)

	visible = true
	if _questions.is_empty():
		_finish_challenge()
		return
	_show_current_question()


func _show_current_question() -> void:
	if _current_index >= _questions.size():
		_finish_challenge()
		return
	_answered_current = false
	_question_start_msec = Time.get_ticks_msec()
	var q: QuestionData = _questions[_current_index]

	if progress_label != null:
		progress_label.text = "Pregunta %d / %d" % [_current_index + 1, _questions.size()]
	if prompt_label != null:
		prompt_label.text = q.prompt
	if hint_label != null:
		hint_label.text = ""
		hint_label.visible = false
	if hint_button != null:
		hint_button.visible = not q.hint.is_empty()
		hint_button.disabled = false
	if feedback_label != null:
		feedback_label.text = ""
	if continue_button != null:
		continue_button.visible = false

	var options: Array[String] = q.get_shuffled_options()
	for i: int in range(_option_buttons.size()):
		var btn: Button = _option_buttons[i]
		if i < options.size():
			btn.text = options[i]
			btn.visible = true
			btn.disabled = false
		else:
			btn.text = ""
			btn.visible = false
			btn.disabled = true


func _on_hint_pressed() -> void:
	if _current_index >= _questions.size():
		return
	var q: QuestionData = _questions[_current_index]
	if hint_label != null and not q.hint.is_empty():
		hint_label.text = "Pista: %s" % q.hint
		hint_label.add_theme_color_override("font_color", COLOR_HINT)
		hint_label.visible = true
	if hint_button != null:
		hint_button.disabled = true


func _on_option_pressed(button_index: int) -> void:
	if _answered_current or _current_index >= _questions.size():
		return
	if button_index < 0 or button_index >= _option_buttons.size():
		return

	_answered_current = true
	var q: QuestionData = _questions[_current_index]
	var selected_text: String = _option_buttons[button_index].text.strip_edges()
	var correct_text: String = q.get_correct_answer_text()
	var is_correct: bool = selected_text == correct_text
	var elapsed_sec: float = maxf(0.1, float(Time.get_ticks_msec() - _question_start_msec) / 1000.0)

	for btn: Button in _option_buttons:
		btn.disabled = true
	if hint_button != null:
		hint_button.disabled = true

	var level_band: String = _context.level_band if _context != null else q.level_band
	var minigame_id: String = _context.minigame_id if _context != null else "challenge"
	var attempt: AttemptRecord = AttemptRecord.create(
		q.topic_id,
		q.id,
		level_band,
		q.difficulty,
		is_correct,
		elapsed_sec,
		minigame_id
	)
	_attempts.append(attempt)
	_history.append({
		"prompt": q.prompt,
		"selected": selected_text,
		"correct_answer": correct_text,
		"is_correct": is_correct,
		"explanation": q.explanation,
	})

	if is_correct:
		_hits += 1
		if feedback_label != null:
			var exp_text: String = (" " + q.explanation) if not q.explanation.is_empty() else ""
			feedback_label.text = "Correcto!%s" % exp_text
			feedback_label.add_theme_color_override("font_color", COLOR_CORRECT)
	else:
		_mistakes += 1
		if feedback_label != null:
			var exp_wrong: String = (" " + q.explanation) if not q.explanation.is_empty() else ""
			feedback_label.text = "Incorrecto. La respuesta correcta es %s.%s" % [correct_text, exp_wrong]
			feedback_label.add_theme_color_override("font_color", COLOR_WRONG)

	if continue_button != null:
		continue_button.text = "Ver Resultado" if (_current_index + 1 >= _questions.size()) else "Siguiente Pregunta"
		continue_button.visible = true


func _on_continue_pressed() -> void:
	_current_index += 1
	if _current_index >= _questions.size():
		_finish_challenge()
	else:
		_show_current_question()


func _finish_challenge() -> void:
	visible = false
	var res: MinigameResult = MinigameResult.new()
	res.minigame_id = _context.minigame_id if _context != null else "challenge"
	res.hits = _hits
	res.mistakes = _mistakes
	var target_hits: int = _context.target_hits if _context != null else maxi(1, _questions.size())
	res.won = _hits >= target_hits
	res.elapsed_sec = maxf(0.1, float(Time.get_ticks_msec() - _challenge_start_msec) / 1000.0)
	res.attempts = _attempts.duplicate()
	res.match_seed = _context.match_seed if _context != null else 0
	res.player_id = _context.player_id if _context != null else "default"
	challenge_finished.emit(res)
