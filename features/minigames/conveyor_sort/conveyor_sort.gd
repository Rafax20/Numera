class_name ConveyorSortMinigame
extends MinigameBase

## Arquetipo 4: Cinta clasificadora de cajas numericas antes de que se agote el tiempo.

const COLOR_CORRECT: Color = Color(0.45, 0.92, 0.65, 1.0)
const COLOR_WRONG: Color = Color(0.98, 0.48, 0.44, 1.0)
const COLOR_HINT: Color = Color(0.96, 0.82, 0.42, 1.0)
const TIME_LIMITS_BY_DIFF: Array[float] = [14.0, 11.0, 9.0]

@onready var hud: MinigameHUD = $VBox/MinigameHUD
@onready var rule_label: Label = $VBox/RuleLabel
@onready var belt_area: Control = $VBox/BeltArea
@onready var crate_card: PanelContainer = $VBox/BeltArea/CrateCard
@onready var crate_label: Label = $VBox/BeltArea/CrateCard/CrateLabel
@onready var hint_label: Label = $VBox/HintLabel
@onready var left_bin_button: Button = $VBox/BinsRow/LeftBinButton
@onready var right_bin_button: Button = $VBox/BinsRow/RightBinButton
@onready var feedback_label: Label = $VBox/FeedbackLabel
@onready var instruction_banner: InstructionBanner = $InstructionBanner

var _questions: Array[QuestionData] = []
var _q_index: int = 0
var _time_limit: float = 14.0
var _time_remaining: float = 14.0
var _correct_bin: int = 0
var _playing: bool = false
var _locked: bool = false
var _advance_timer: float = 0.0


func _ready() -> void:
	if left_bin_button != null:
		left_bin_button.pressed.connect(_on_bin_pressed.bind(0))
	if right_bin_button != null:
		right_bin_button.pressed.connect(_on_bin_pressed.bind(1))
	if hud != null:
		hud.hint_requested.connect(_on_hint_requested)
	if instruction_banner != null:
		instruction_banner.start_pressed.connect(_on_instructions_closed)


func _on_setup(ctx: MinigameContext) -> void:
	_questions = _get_questions_list()
	_q_index = 0
	_playing = false
	_locked = false
	_advance_timer = 0.0
	var diff: int = clampi(ctx.difficulty if ctx != null else 0, 0, 2)
	_time_limit = TIME_LIMITS_BY_DIFF[diff]
	_time_remaining = _time_limit
	if _questions.size() > 0:
		_target_hits = mini(_target_hits, _questions.size())
	if hud != null:
		hud.configure("Cinta Clasificadora", diff, false, true, true)
		hud.update_stats(_hits, _target_hits, _lives, _max_lives)


func _on_start() -> void:
	if _questions.is_empty():
		_finish_minigame(_build_result(false))
		return
	if instruction_banner != null:
		instruction_banner.show_instructions(
			"Cinta Clasificadora",
			"Clasifica cada caja antes de que llegue al final de la cinta. Usa los botones o las flechas Izquierda / Derecha.",
			"Resuelve mentalmente el valor antes de elegir la tolva correcta."
		)
	else:
		_on_instructions_closed()


func _on_instructions_closed() -> void:
	_playing = true
	_show_question()


func _process(delta: float) -> void:
	if not _playing or _is_finished:
		return
	if _locked:
		_advance_timer -= delta
		if _advance_timer <= 0.0:
			_advance_or_finish()
		return
	_time_remaining = maxf(0.0, _time_remaining - delta)
	var ratio: float = _time_remaining / maxf(0.1, _time_limit)
	if hud != null:
		hud.set_timer_ratio(ratio)
	if crate_card != null and belt_area != null:
		var travel: float = maxf(80.0, belt_area.size.x - crate_card.size.x - 40.0)
		crate_card.position.x = 20.0 + travel * (1.0 - ratio)
	if _time_remaining <= 0.0:
		_resolve_answer(-1, true)


func _unhandled_input(event: InputEvent) -> void:
	if not _playing or _locked or _is_finished:
		return
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_LEFT or ke.keycode == KEY_A:
				_on_bin_pressed(0)
			elif ke.keycode == KEY_RIGHT or ke.keycode == KEY_D:
				_on_bin_pressed(1)


func _show_question() -> void:
	if _q_index >= _questions.size():
		_finish_minigame(_build_result(_hits >= _target_hits))
		return
	_locked = false
	_time_remaining = _time_limit
	_begin_question_timer()
	var q: QuestionData = _questions[_q_index]
	if crate_label != null:
		crate_label.text = q.prompt
	if crate_card != null and belt_area != null:
		crate_card.position = Vector2(20.0, maxf(18.0, (belt_area.size.y - crate_card.size.y) * 0.5))
	if hint_label != null:
		hint_label.text = ""
		hint_label.visible = false
	if hud != null:
		hud.set_timer_ratio(1.0)
		hud.set_hint_enabled(not q.hint.is_empty())
		hud.update_stats(_hits, _target_hits, _lives, _max_lives)

	var ans_text: String = q.get_correct_answer_text()
	if ans_text.is_valid_int():
		var val: int = ans_text.to_int()
		if _q_index % 2 == 0:
			_correct_bin = 0 if (absi(val) % 2 == 0) else 1
			if rule_label != null:
				rule_label.text = "Caja %d / %d - Clasifica su resultado por PARIDAD" % [_q_index + 1, _questions.size()]
			if left_bin_button != null:
				left_bin_button.text = "<- PAR"
			if right_bin_button != null:
				right_bin_button.text = "IMPAR ->"
		else:
			var offset: int = _rng.randi_range(1, 5)
			var is_less: bool = (_rng.randi_range(0, 1) == 0)
			var pivot: int = val + offset if is_less else val - offset
			if pivot <= 0:
				pivot = maxi(1, val + 2)
			_correct_bin = 0 if (val < pivot) else 1
			if rule_label != null:
				rule_label.text = "Caja %d / %d - Compara el resultado con %d" % [_q_index + 1, _questions.size(), pivot]
			if left_bin_button != null:
				left_bin_button.text = "<- MENOR QUE %d" % pivot
			if right_bin_button != null:
				right_bin_button.text = "%d O MAYOR ->" % pivot
	else:
		var opts: Array[String] = _get_shuffled_options(q)
		var alt: String = opts[0] if opts[0] != ans_text else (opts[1] if opts.size() > 1 else "Otro")
		var pair: Array[String] = [ans_text, alt]
		_shuffle_strings_deterministic(pair)
		_correct_bin = 0 if pair[0] == ans_text else 1
		if rule_label != null:
			rule_label.text = "Caja %d / %d - Elige la respuesta correcta" % [_q_index + 1, _questions.size()]
		if left_bin_button != null:
			left_bin_button.text = "<- " + pair[0]
		if right_bin_button != null:
			right_bin_button.text = pair[1] + " ->"

	if left_bin_button != null:
		left_bin_button.disabled = false
	if right_bin_button != null:
		right_bin_button.disabled = false
	if feedback_label != null:
		feedback_label.text = ""


func _on_hint_requested() -> void:
	if _q_index >= _questions.size():
		return
	var q: QuestionData = _questions[_q_index]
	if hint_label != null and not q.hint.is_empty():
		hint_label.text = "Pista: " + q.hint
		hint_label.add_theme_color_override("font_color", COLOR_HINT)
		hint_label.visible = true
	if hud != null:
		hud.set_hint_enabled(false)


func _on_bin_pressed(bin_index: int) -> void:
	_resolve_answer(bin_index, false)


func _resolve_answer(bin_index: int, timed_out: bool) -> void:
	if not _playing or _locked or _is_finished or _q_index >= _questions.size():
		return
	_locked = true
	_advance_timer = 0.85
	if left_bin_button != null:
		left_bin_button.disabled = true
	if right_bin_button != null:
		right_bin_button.disabled = true

	var q: QuestionData = _questions[_q_index]
	var is_ok: bool = (not timed_out) and (bin_index == _correct_bin)
	_record_attempt(q, is_ok)
	if hud != null:
		hud.update_stats(_hits, _target_hits, _lives, _max_lives)
		hud.set_hint_enabled(false)

	if feedback_label != null:
		if is_ok:
			feedback_label.text = "Clasificacion correcta! (%s = %s)" % [q.prompt, q.get_correct_answer_text()]
			feedback_label.add_theme_color_override("font_color", COLOR_CORRECT)
		elif timed_out:
			feedback_label.text = "Se acabo el tiempo. %s" % q.explanation
			feedback_label.add_theme_color_override("font_color", COLOR_WRONG)
		else:
			feedback_label.text = "Tolva equivocada. %s" % q.explanation
			feedback_label.add_theme_color_override("font_color", COLOR_WRONG)


func _advance_or_finish() -> void:
	if _hits >= _target_hits:
		_finish_minigame(_build_result(true))
		return
	if _lives <= 0:
		_finish_minigame(_build_result(false))
		return
	_q_index += 1
	if _q_index >= _questions.size():
		_finish_minigame(_build_result(_hits >= _target_hits))
		return
	_show_question()
