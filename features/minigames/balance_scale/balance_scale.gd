class_name BalanceScaleMinigame
extends MinigameBase

## Arquetipo 2: Balanza prehistorica donde se elige el peso equivalente.

const COLOR_CORRECT: Color = Color(0.45, 0.92, 0.65, 1.0)
const COLOR_WRONG: Color = Color(0.98, 0.48, 0.44, 1.0)
const COLOR_HINT: Color = Color(0.96, 0.82, 0.42, 1.0)
const COLOR_BEAM: Color = Color(0.898, 0.663, 0.235, 1.0)
const COLOR_STONE: Color = Color(0.48, 0.56, 0.52, 1.0)
const COLOR_CREAM: Color = Color(0.97, 0.95, 0.89, 1.0)

@onready var hud: MinigameHUD = $VBox/MinigameHUD
@onready var scale_canvas: Control = $VBox/ScaleCanvas
@onready var hint_label: Label = $VBox/HintLabel
@onready var options_grid: GridContainer = $VBox/OptionsGrid
@onready var feedback_label: Label = $VBox/FeedbackLabel
@onready var scratchpad: Scratchpad = $Scratchpad
@onready var instruction_banner: InstructionBanner = $InstructionBanner

var _questions: Array[QuestionData] = []
var _q_index: int = 0
var _option_buttons: Array[Button] = []
var _beam_angle: float = -0.18
var _beam_color: Color = COLOR_BEAM
var _left_text: String = ""
var _right_text: String = "?"
var _playing: bool = false
var _locked: bool = false
var _advance_timer: float = 0.0


func _ready() -> void:
	_cache_buttons()
	if scale_canvas != null:
		scale_canvas.draw.connect(_on_scale_draw)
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
	_beam_angle = -0.18
	_beam_color = COLOR_BEAM
	if _questions.size() > 0:
		_target_hits = mini(_target_hits, _questions.size())
	var diff: int = clampi(ctx.difficulty if ctx != null else 0, 0, 2)
	if hud != null:
		hud.configure("Balanza Prehistorica", diff, true, true, false)
		hud.update_stats(_hits, _target_hits, _lives, _max_lives)


func _on_start() -> void:
	if _questions.is_empty():
		_finish_minigame(_build_result(false))
		return
	if instruction_banner != null:
		instruction_banner.show_instructions(
			"Balanza Prehistorica",
			"Elige la ficha numerica que equilibra la balanza con el mismo valor que la expresion.",
			"Puedes abrir la Pizarra arriba para hacer tus calculos."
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


func _show_question() -> void:
	if _q_index >= _questions.size():
		_finish_minigame(_build_result(_hits >= _target_hits))
		return
	_locked = false
	_begin_question_timer()
	var q: QuestionData = _questions[_q_index]
	_left_text = q.prompt
	_right_text = "?"
	_beam_color = COLOR_BEAM
	_animate_beam(-0.18)

	if hint_label != null:
		hint_label.text = ""
		hint_label.visible = false
	if feedback_label != null:
		feedback_label.text = "Equilibra el plato derecho (%d / %d)" % [_q_index + 1, _questions.size()]
		feedback_label.remove_theme_color_override("font_color")
	if hud != null:
		hud.set_hint_enabled(not q.hint.is_empty())
		hud.update_stats(_hits, _target_hits, _lives, _max_lives)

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


func _animate_beam(target_angle: float) -> void:
	if not is_inside_tree():
		_beam_angle = target_angle
		if scale_canvas != null:
			scale_canvas.queue_redraw()
		return
	var tween: Tween = create_tween()
	tween.tween_method(func(val: float) -> void:
		_beam_angle = val
		if scale_canvas != null:
			scale_canvas.queue_redraw(), _beam_angle, target_angle, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_scale_draw() -> void:
	if scale_canvas == null:
		return
	var sz: Vector2 = scale_canvas.size
	var cx: float = sz.x * 0.5
	var base_y: float = sz.y * 0.84
	var pivot: Vector2 = Vector2(cx, sz.y * 0.34)
	var half_len: float = minf(sz.x * 0.3, 250.0)

	# Fulcro de piedra
	var tri: PackedVector2Array = PackedVector2Array([
		pivot + Vector2(0.0, 4.0),
		Vector2(cx - 56.0, base_y),
		Vector2(cx + 56.0, base_y),
	])
	scale_canvas.draw_colored_polygon(tri, COLOR_STONE)
	scale_canvas.draw_rect(Rect2(cx - 110.0, base_y, 220.0, 14.0), COLOR_STONE)

	var left_end: Vector2 = pivot + Vector2(-half_len, 0.0).rotated(_beam_angle)
	var right_end: Vector2 = pivot + Vector2(half_len, 0.0).rotated(_beam_angle)
	scale_canvas.draw_line(left_end, right_end, _beam_color, 10.0, true)
	scale_canvas.draw_circle(pivot, 12.0, COLOR_CREAM)

	_draw_pan(left_end, _left_text, Color(0.16, 0.36, 0.29, 1.0))
	_draw_pan(right_end, _right_text, Color(0.22, 0.32, 0.3, 1.0))


func _draw_pan(anchor: Vector2, label_text: String, fill_color: Color) -> void:
	var pan_y: float = anchor.y + 68.0
	scale_canvas.draw_line(anchor, Vector2(anchor.x - 58.0, pan_y), COLOR_CREAM, 2.5, true)
	scale_canvas.draw_line(anchor, Vector2(anchor.x + 58.0, pan_y), COLOR_CREAM, 2.5, true)
	var box_rect: Rect2 = Rect2(anchor.x - 110.0, pan_y - 34.0, 220.0, 56.0)
	scale_canvas.draw_rect(box_rect, fill_color, true)
	scale_canvas.draw_rect(box_rect, _beam_color, false, 3.0)
	var font: Font = get_theme_default_font()
	var display: String = label_text if label_text.length() <= 24 else label_text.substr(0, 21) + "..."
	if font != null:
		var text_size: Vector2 = font.get_string_size(display, HORIZONTAL_ALIGNMENT_CENTER, 200.0, 22)
		var text_pos: Vector2 = Vector2(anchor.x - minf(text_size.x * 0.5, 96.0), pan_y + 2.0)
		scale_canvas.draw_string(font, text_pos, display, HORIZONTAL_ALIGNMENT_CENTER, 200.0, 22, COLOR_CREAM)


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
	if not _playing or _locked or _is_finished:
		return
	if button_index < 0 or button_index >= _option_buttons.size() or _q_index >= _questions.size():
		return
	_locked = true
	_advance_timer = 0.9

	var selected: String = _option_buttons[button_index].text.strip_edges()
	var q: QuestionData = _questions[_q_index]
	var correct: String = q.get_correct_answer_text()
	var is_ok: bool = selected == correct
	_right_text = selected

	for b: Button in _option_buttons:
		b.disabled = true
	_record_attempt(q, is_ok)
	if hud != null:
		hud.update_stats(_hits, _target_hits, _lives, _max_lives)
		hud.set_hint_enabled(false)

	if is_ok:
		_beam_color = COLOR_CORRECT
		_animate_beam(0.0)
		if feedback_label != null:
			feedback_label.text = "Equilibrada! %s" % q.explanation
			feedback_label.add_theme_color_override("font_color", COLOR_CORRECT)
	else:
		_beam_color = COLOR_WRONG
		_animate_beam(0.22)
		if feedback_label != null:
			feedback_label.text = "Desequilibrada. Era %s. %s" % [correct, q.explanation]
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
