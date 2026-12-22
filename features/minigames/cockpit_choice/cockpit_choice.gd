class_name CockpitChoiceMinigame
extends MinigameBase

## Arquetipo 7: Decision rapida en las 3 compuertas del Puente de Bifurcacion (casilla 12).

const COLOR_CORRECT: Color = Color(0.45, 0.92, 0.65, 1.0)
const COLOR_WRONG: Color = Color(0.98, 0.48, 0.44, 1.0)
const COLOR_HINT: Color = Color(0.96, 0.82, 0.42, 1.0)
const TIME_LIMITS_BY_DIFF: Array[float] = [16.0, 13.0, 10.0]
const GATE_NAMES: Array[String] = ["Compuerta A", "Compuerta B", "Compuerta C"]

@onready var hud: MinigameHUD = $VBox/MinigameHUD
@onready var prompt_label: Label = $VBox/PromptCard/PromptVBox/PromptLabel
@onready var hint_label: Label = $VBox/PromptCard/PromptVBox/HintLabel
@onready var gates_row: HBoxContainer = $VBox/GatesRow
@onready var feedback_label: Label = $VBox/FeedbackLabel
@onready var instruction_banner: InstructionBanner = $InstructionBanner

var _questions: Array[QuestionData] = []
var _q_index: int = 0
var _gate_buttons: Array[Button] = []
var _time_limit: float = 16.0
var _time_remaining: float = 16.0
var _playing: bool = false
var _locked: bool = false
var _advance_timer: float = 0.0


func _ready() -> void:
	_cache_gates()
	if hud != null:
		hud.hint_requested.connect(_on_hint_requested)
	if instruction_banner != null:
		instruction_banner.start_pressed.connect(_on_instructions_closed)


func _cache_gates() -> void:
	_gate_buttons.clear()
	if gates_row == null:
		return
	var idx: int = 0
	for child: Node in gates_row.get_children():
		if child is Button:
			var btn: Button = child as Button
			_gate_buttons.append(btn)
			var captured: int = idx
			if not btn.pressed.is_connected(_on_gate_pressed.bind(captured)):
				btn.pressed.connect(_on_gate_pressed.bind(captured))
			idx += 1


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
		hud.configure("Compuertas del Atajo", diff, false, true, true)
		hud.update_stats(_hits, _target_hits, _lives, _max_lives)


func _on_start() -> void:
	if _questions.is_empty():
		_finish_minigame(_build_result(false))
		return
	if instruction_banner != null:
		instruction_banner.show_instructions(
			"Compuertas del Atajo",
			"Elige la compuerta correcta antes de que se cierre el puente para desbloquear la ruta corta.",
			"Puedes usar las teclas 1, 2 o 3 para decidir mas rapido."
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
	if hud != null:
		hud.set_timer_ratio(_time_remaining / maxf(0.1, _time_limit))
	if _time_remaining <= 0.0:
		_resolve_gate(-1, true)


func _unhandled_input(event: InputEvent) -> void:
	if not _playing or _locked or _is_finished:
		return
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			match ke.keycode:
				KEY_1:
					_on_gate_pressed(0)
				KEY_2:
					_on_gate_pressed(1)
				KEY_3:
					_on_gate_pressed(2)


func _show_question() -> void:
	if _q_index >= _questions.size():
		_finish_minigame(_build_result(_hits >= _target_hits))
		return
	_locked = false
	_time_remaining = _time_limit
	_begin_question_timer()
	var q: QuestionData = _questions[_q_index]
	if prompt_label != null:
		prompt_label.text = q.prompt
	if hint_label != null:
		hint_label.text = ""
		hint_label.visible = false
	if feedback_label != null:
		feedback_label.text = "Decision %d / %d - Elige la compuerta correcta (1, 2 o 3)" % [_q_index + 1, _questions.size()]
		feedback_label.remove_theme_color_override("font_color")
	if hud != null:
		hud.set_timer_ratio(1.0)
		hud.set_hint_enabled(not q.hint.is_empty())
		hud.update_stats(_hits, _target_hits, _lives, _max_lives)

	var three_opts: Array[String] = _build_three_options(q)
	for i: int in range(_gate_buttons.size()):
		var btn: Button = _gate_buttons[i]
		if i < three_opts.size():
			btn.text = "%s\n%s" % [GATE_NAMES[i], three_opts[i]]
			btn.set_meta("answer_value", three_opts[i])
			btn.visible = true
			btn.disabled = false
		else:
			btn.visible = false
			btn.disabled = true


func _build_three_options(q: QuestionData) -> Array[String]:
	var correct: String = q.get_correct_answer_text()
	var opts: Array[String] = [correct]
	var dists: Array[String] = []
	for raw_d: Variant in q.distractors:
		var dt: String = str(raw_d).strip_edges()
		if not dt.is_empty() and dt != correct and not dists.has(dt):
			dists.append(dt)
	_shuffle_strings_deterministic(dists)
	for d: String in dists:
		if opts.size() >= 3:
			break
		opts.append(d)
	_shuffle_strings_deterministic(opts)
	return opts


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


func _on_gate_pressed(gate_index: int) -> void:
	_resolve_gate(gate_index, false)


func _resolve_gate(gate_index: int, timed_out: bool) -> void:
	if not _playing or _locked or _is_finished or _q_index >= _questions.size():
		return
	_locked = true
	_advance_timer = 0.85
	for b: Button in _gate_buttons:
		b.disabled = true

	var q: QuestionData = _questions[_q_index]
	var correct: String = q.get_correct_answer_text()
	var chosen: String = ""
	if not timed_out and gate_index >= 0 and gate_index < _gate_buttons.size():
		chosen = str(_gate_buttons[gate_index].get_meta("answer_value", "")).strip_edges()
	var is_ok: bool = (not timed_out) and (chosen == correct)
	_record_attempt(q, is_ok)
	if hud != null:
		hud.update_stats(_hits, _target_hits, _lives, _max_lives)
		hud.set_hint_enabled(false)

	if feedback_label != null:
		if is_ok:
			feedback_label.text = "Compuerta abierta! %s" % q.explanation
			feedback_label.add_theme_color_override("font_color", COLOR_CORRECT)
		elif timed_out:
			feedback_label.text = "Tiempo agotado. La correcta era %s." % correct
			feedback_label.add_theme_color_override("font_color", COLOR_WRONG)
		else:
			feedback_label.text = "Compuerta equivocada. La correcta era %s." % correct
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
