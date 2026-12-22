class_name ArcadeTargetsMinigame
extends MinigameBase

## Arquetipo 1: Objetivos en movimiento por carriles (atajos 1..4 o clic).

const COLOR_CORRECT: Color = Color(0.45, 0.92, 0.65, 1.0)
const COLOR_WRONG: Color = Color(0.98, 0.48, 0.44, 1.0)
const COLOR_HINT: Color = Color(0.96, 0.82, 0.42, 1.0)
const SPEEDS_BY_DIFF: Array[float] = [90.0, 135.0, 180.0]

@onready var hud: MinigameHUD = $VBox/MinigameHUD
@onready var prompt_label: Label = $VBox/PromptCard/PromptVBox/PromptLabel
@onready var hint_label: Label = $VBox/PromptCard/PromptVBox/HintLabel
@onready var feedback_label: Label = $VBox/FeedbackLabel
@onready var arena: Control = $VBox/Arena
@onready var instruction_banner: InstructionBanner = $InstructionBanner

var _questions: Array[QuestionData] = []
var _q_index: int = 0
var _target_buttons: Array[Button] = []
var _velocities: Array[float] = []
var _lane_ratios: Array[float] = [0.08, 0.31, 0.54, 0.77]
var _playing: bool = false
var _locked: bool = false
var _advance_timer: float = 0.0
var _speed: float = 90.0


func _ready() -> void:
	_cache_targets()
	if hud != null:
		hud.hint_requested.connect(_on_hint_requested)
	if instruction_banner != null:
		instruction_banner.start_pressed.connect(_on_instructions_closed)


func _cache_targets() -> void:
	_target_buttons.clear()
	_velocities.clear()
	if arena == null:
		return
	var idx: int = 0
	for child: Node in arena.get_children():
		if child is Button:
			var btn: Button = child as Button
			_target_buttons.append(btn)
			var dir: float = 1.0 if (idx % 2 == 0) else -1.0
			_velocities.append(dir)
			var captured: int = idx
			if not btn.pressed.is_connected(_on_target_pressed.bind(captured)):
				btn.pressed.connect(_on_target_pressed.bind(captured))
			idx += 1


func _on_setup(ctx: MinigameContext) -> void:
	_questions = _get_questions_list()
	_q_index = 0
	_playing = false
	_locked = false
	_advance_timer = 0.0
	var diff: int = clampi(ctx.difficulty if ctx != null else 0, 0, 2)
	_speed = SPEEDS_BY_DIFF[diff]
	if _questions.size() > 0:
		_target_hits = mini(_target_hits, _questions.size())
	if hud != null:
		hud.configure("Objetivos del Valle", diff, false, true, false)
		hud.update_stats(_hits, _target_hits, _lives, _max_lives)


func _on_start() -> void:
	if _questions.is_empty():
		_finish_minigame(_build_result(false))
		return
	if instruction_banner != null:
		instruction_banner.show_instructions(
			"Objetivos del Valle",
			"Haz clic en el blanco movil con el resultado correcto (o pulsa las teclas 1 a 4).",
			"Observa el enunciado arriba antes de pulsar."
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
	if arena == null:
		return
	var arena_w: float = maxf(320.0, arena.size.x)
	var arena_h: float = maxf(240.0, arena.size.y)
	for i: int in range(_target_buttons.size()):
		var btn: Button = _target_buttons[i]
		if not btn.visible:
			continue
		var vel: float = _velocities[i] * _speed * (1.0 + float(i) * 0.08)
		var next_x: float = btn.position.x + vel * delta
		var max_x: float = maxf(12.0, arena_w - btn.size.x - 12.0)
		if next_x <= 12.0:
			next_x = 12.0
			_velocities[i] = absf(_velocities[i])
		elif next_x >= max_x:
			next_x = max_x
			_velocities[i] = -absf(_velocities[i])
		btn.position.x = next_x
		btn.position.y = arena_h * _lane_ratios[mini(i, _lane_ratios.size() - 1)]


func _unhandled_input(event: InputEvent) -> void:
	if not _playing or _locked or _is_finished:
		return
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			var idx: int = -1
			match ke.keycode:
				KEY_1:
					idx = 0
				KEY_2:
					idx = 1
				KEY_3:
					idx = 2
				KEY_4:
					idx = 3
			if idx >= 0 and idx < _target_buttons.size() and _target_buttons[idx].visible:
				_on_target_pressed(idx)


func _show_question() -> void:
	if _q_index >= _questions.size():
		_finish_minigame(_build_result(_hits >= _target_hits))
		return
	_locked = false
	_begin_question_timer()
	var q: QuestionData = _questions[_q_index]
	if prompt_label != null:
		prompt_label.text = q.prompt
	if hint_label != null:
		hint_label.text = ""
		hint_label.visible = false
	if feedback_label != null:
		feedback_label.text = "Pregunta %d / %d - Teclas rapidas: 1, 2, 3, 4" % [_q_index + 1, _questions.size()]
		feedback_label.remove_theme_color_override("font_color")
	if hud != null:
		hud.set_hint_enabled(not q.hint.is_empty())
		hud.update_stats(_hits, _target_hits, _lives, _max_lives)

	var options: Array[String] = _get_shuffled_options(q)
	var arena_w: float = maxf(640.0, arena.size.x if arena != null else 960.0)
	var arena_h: float = maxf(240.0, arena.size.y if arena != null else 340.0)
	for i: int in range(_target_buttons.size()):
		var btn: Button = _target_buttons[i]
		if i < options.size():
			btn.text = "%d) %s" % [i + 1, options[i]]
			btn.set_meta("answer_value", options[i])
			btn.visible = true
			btn.disabled = false
			var start_x: float = _rng.randf_range(24.0, maxf(60.0, arena_w - 220.0))
			btn.position = Vector2(start_x, arena_h * _lane_ratios[mini(i, _lane_ratios.size() - 1)])
			_velocities[i] = 1.0 if ((i + _q_index) % 2 == 0) else -1.0
		else:
			btn.visible = false
			btn.disabled = true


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


func _on_target_pressed(button_index: int) -> void:
	if not _playing or _locked or _is_finished:
		return
	if button_index < 0 or button_index >= _target_buttons.size():
		return
	if _q_index >= _questions.size():
		return
	_locked = true
	_advance_timer = 0.85

	var btn: Button = _target_buttons[button_index]
	var chosen: String = str(btn.get_meta("answer_value", "")).strip_edges()
	var q: QuestionData = _questions[_q_index]
	var correct: String = q.get_correct_answer_text()
	var is_ok: bool = chosen == correct

	for b: Button in _target_buttons:
		b.disabled = true
	_record_attempt(q, is_ok)
	if hud != null:
		hud.update_stats(_hits, _target_hits, _lives, _max_lives)
		hud.set_hint_enabled(false)

	if feedback_label != null:
		if is_ok:
			feedback_label.text = "Acertaste! %s" % q.explanation
			feedback_label.add_theme_color_override("font_color", COLOR_CORRECT)
		else:
			feedback_label.text = "Era %s. %s" % [correct, q.explanation]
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
