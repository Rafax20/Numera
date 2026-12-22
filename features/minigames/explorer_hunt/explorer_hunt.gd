class_name ExplorerHuntMinigame
extends MinigameBase

## Arquetipo 5: Expedicion guiada por 3 estaciones del valle con pizarra borrador.

const COLOR_CORRECT: Color = Color(0.45, 0.92, 0.65, 1.0)
const COLOR_WRONG: Color = Color(0.98, 0.48, 0.44, 1.0)
const COLOR_HINT: Color = Color(0.96, 0.82, 0.42, 1.0)
const COLOR_MUTED: Color = Color(0.32, 0.44, 0.39, 1.0)
const COLOR_CREAM: Color = Color(0.97, 0.95, 0.89, 1.0)
const TOTAL_STATIONS: int = 3

@onready var hud: MinigameHUD = $VBox/MinigameHUD
@onready var trail_canvas: Control = $VBox/TrailCanvas
@onready var station_label: Label = $VBox/ChallengeCard/CardVBox/StationLabel
@onready var prompt_label: Label = $VBox/ChallengeCard/CardVBox/PromptLabel
@onready var hint_label: Label = $VBox/ChallengeCard/CardVBox/HintLabel
@onready var options_grid: GridContainer = $VBox/OptionsGrid
@onready var feedback_label: Label = $VBox/FeedbackLabel
@onready var scratchpad: Scratchpad = $Scratchpad
@onready var instruction_banner: InstructionBanner = $InstructionBanner

var _questions: Array[QuestionData] = []
var _q_index: int = 0
var _option_buttons: Array[Button] = []
var _playing: bool = false
var _locked: bool = false
var _advance_timer: float = 0.0


func _ready() -> void:
	_cache_buttons()
	if trail_canvas != null:
		trail_canvas.draw.connect(_on_trail_draw)
	if hud != null:
		hud.hint_requested.connect(_on_hint_requested)
		hud.scratchpad_toggled.connect(_on_scratchpad_toggled)
	if scratchpad != null:
		scratchpad.closed.connect(_on_scratchpad_closed)
	if instruction_banner != null:
		instruction_banner.start_pressed.connect(_on_instructions_closed)


func _cache_buttons() -> void:
	_option_buttons.clear()
	if options_grid == null:
		return
	var idx: int = 0
	for child: Node in options_grid.get_children():
		if child is Button:
			var btn: Button = child as Button
			_option_buttons.append(btn)
			var captured: int = idx
			if not btn.pressed.is_connected(_on_option_pressed.bind(captured)):
				btn.pressed.connect(_on_option_pressed.bind(captured))
			idx += 1


func _on_setup(ctx: MinigameContext) -> void:
	_questions = _get_questions_list()
	_q_index = 0
	_playing = false
	_locked = false
	_advance_timer = 0.0
	if _questions.size() > 0:
		_target_hits = mini(_target_hits, _questions.size())
	var diff: int = clampi(ctx.difficulty if ctx != null else 0, 0, 2)
	if hud != null:
		hud.configure("Expedicion por Etapas", diff, true, true, false)
		hud.update_stats(_hits, _target_hits, _lives, _max_lives)


func _on_start() -> void:
	if _questions.is_empty():
		_finish_minigame(_build_result(false))
		return
	if instruction_banner != null:
		instruction_banner.show_instructions(
			"Expedicion por Etapas",
			"Avanza por las 3 estaciones del valle resolviendo cada pista numerica.",
			"Abre la Pizarra si deseas anotar operaciones paso a paso."
		)
	else:
		_on_instructions_closed()


func _on_instructions_closed() -> void:
	_playing = true
	_show_question()


func _process(delta: float) -> void:
	if _locked and _playing and not _is_finished:
		_advance_timer -= delta
		if _advance_timer <= 0.0:
			_advance_or_finish()


func _show_question() -> void:
	if _q_index >= _questions.size():
		_finish_minigame(_build_result(_hits >= _target_hits))
		return
	_locked = false
	_begin_question_timer()
	var q: QuestionData = _questions[_q_index]
	var station_num: int = mini(_hits + 1, TOTAL_STATIONS)
	if station_label != null:
		station_label.text = "Estacion %d de %d  |  Pregunta %d / %d" % [station_num, TOTAL_STATIONS, _q_index + 1, _questions.size()]
	if prompt_label != null:
		prompt_label.text = q.prompt
	if hint_label != null:
		hint_label.text = ""
		hint_label.visible = false
	if feedback_label != null:
		feedback_label.text = ""
	if hud != null:
		hud.set_hint_enabled(not q.hint.is_empty())
		hud.update_stats(_hits, _target_hits, _lives, _max_lives)
	if trail_canvas != null:
		trail_canvas.queue_redraw()

	var options: Array[String] = _get_shuffled_options(q)
	for i: int in range(_option_buttons.size()):
		var btn: Button = _option_buttons[i]
		if i < options.size():
			btn.text = options[i]
			btn.visible = true
			btn.disabled = false
		else:
			btn.visible = false
			btn.disabled = true


func _on_trail_draw() -> void:
	if trail_canvas == null:
		return
	var sz: Vector2 = trail_canvas.size
	var cy: float = sz.y * 0.5
	var margin_x: float = minf(160.0, sz.x * 0.18)
	var span: float = maxf(160.0, sz.x - margin_x * 2.0)
	var nodes: Array[Vector2] = [
		Vector2(margin_x, cy + 12.0),
		Vector2(margin_x + span * 0.5, cy - 14.0),
		Vector2(margin_x + span, cy + 12.0),
	]

	for s: int in range(nodes.size() - 1):
		var seg_color: Color = COLOR_CORRECT if _hits > s else COLOR_MUTED
		trail_canvas.draw_dashed_line(nodes[s], nodes[s + 1], seg_color, 5.0, 12.0, true)

	var font: Font = get_theme_default_font()
	for i: int in range(nodes.size()):
		var pos: Vector2 = nodes[i]
		var col: Color = COLOR_MUTED
		if i < _hits:
			col = COLOR_CORRECT
		elif i == _hits:
			col = COLOR_HINT
		trail_canvas.draw_circle(pos, 26.0, col)
		trail_canvas.draw_arc(pos, 31.0, 0.0, TAU, 32, COLOR_CREAM, 2.5, true)
		if font != null:
			var num_str: String = str(i + 1)
			trail_canvas.draw_string(font, pos + Vector2(-7.0, 8.0), num_str, HORIZONTAL_ALIGNMENT_CENTER, 16.0, 22, Color(0.08, 0.15, 0.13, 1.0))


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


func _on_scratchpad_toggled(enabled: bool) -> void:
	if scratchpad != null:
		scratchpad.visible = enabled


func _on_scratchpad_closed() -> void:
	if hud != null:
		hud.set_scratchpad_pressed(false)


func _on_option_pressed(button_index: int) -> void:
	if not _playing or _locked or _is_finished or _q_index >= _questions.size():
		return
	if button_index < 0 or button_index >= _option_buttons.size():
		return
	_locked = true
	_advance_timer = 0.85

	var chosen: String = _option_buttons[button_index].text.strip_edges()
	var q: QuestionData = _questions[_q_index]
	var correct: String = q.get_correct_answer_text()
	var is_ok: bool = chosen == correct

	for b: Button in _option_buttons:
		b.disabled = true
	_record_attempt(q, is_ok)
	if hud != null:
		hud.update_stats(_hits, _target_hits, _lives, _max_lives)
		hud.set_hint_enabled(false)
	if trail_canvas != null:
		trail_canvas.queue_redraw()

	if feedback_label != null:
		if is_ok:
			feedback_label.text = "Estacion descubierta! %s" % q.explanation
			feedback_label.add_theme_color_override("font_color", COLOR_CORRECT)
		else:
			feedback_label.text = "Respuesta correcta: %s. %s" % [correct, q.explanation]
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
