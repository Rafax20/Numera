class_name CircuitMatchMinigame
extends MinigameBase

## Arquetipo 3: Conectar pares de expresiones matematicas y resultados.

const COLOR_CORRECT: Color = Color(0.45, 0.92, 0.65, 1.0)
const COLOR_WRONG: Color = Color(0.98, 0.48, 0.44, 1.0)
const COLOR_HINT: Color = Color(0.96, 0.82, 0.42, 1.0)
const COLOR_AMBER: Color = Color(0.96, 0.77, 0.33, 1.0)

@onready var hud: MinigameHUD = $VBox/MinigameHUD
@onready var board_area: Control = $VBox/BoardArea
@onready var left_column: VBoxContainer = $VBox/BoardArea/Columns/LeftColumn
@onready var right_column: VBoxContainer = $VBox/BoardArea/Columns/RightColumn
@onready var lines_overlay: Control = $VBox/BoardArea/LinesOverlay
@onready var hint_label: Label = $VBox/HintLabel
@onready var feedback_label: Label = $VBox/FeedbackLabel
@onready var instruction_banner: InstructionBanner = $InstructionBanner

var _pair_questions: Array[QuestionData] = []
var _left_buttons: Array[Button] = []
var _right_buttons: Array[Button] = []
var _right_answers: Array[String] = []
var _matched_left: Array[bool] = []
var _matched_pairs: Array[Dictionary] = []
var _selected_left: int = -1
var _selected_right: int = -1
var _playing: bool = false
var _locked: bool = false
var _finish_timer: float = 0.0
var _pending_win: bool = false


func _ready() -> void:
	_cache_columns()
	if lines_overlay != null:
		lines_overlay.draw.connect(_on_lines_draw)
	if hud != null:
		hud.hint_requested.connect(_on_hint_requested)
	if instruction_banner != null:
		instruction_banner.start_pressed.connect(_on_instructions_closed)


func _cache_columns() -> void:
	_left_buttons.clear()
	_right_buttons.clear()
	if left_column != null:
		var li: int = 0
		for child: Node in left_column.get_children():
			if child is Button:
				var btn: Button = child as Button
				_left_buttons.append(btn)
				var captured: int = li
				if not btn.pressed.is_connected(_on_left_pressed.bind(captured)):
					btn.pressed.connect(_on_left_pressed.bind(captured))
				li += 1
	if right_column != null:
		var ri: int = 0
		for child: Node in right_column.get_children():
			if child is Button:
				var btn: Button = child as Button
				_right_buttons.append(btn)
				var captured: int = ri
				if not btn.pressed.is_connected(_on_right_pressed.bind(captured)):
					btn.pressed.connect(_on_right_pressed.bind(captured))
				ri += 1


func _on_setup(ctx: MinigameContext) -> void:
	var all_q: Array[QuestionData] = _get_questions_list()
	_pair_questions = []
	var take_count: int = mini(4, all_q.size())
	var used_answers: Array[String] = []
	for i: int in range(all_q.size()):
		if _pair_questions.size() >= take_count:
			break
		var q: QuestionData = all_q[i]
		var ans: String = q.get_correct_answer_text()
		if not used_answers.has(ans):
			used_answers.append(ans)
			_pair_questions.append(q)
	if _pair_questions.is_empty() and not all_q.is_empty():
		_pair_questions.append(all_q[0])

	_target_hits = maxi(1, _pair_questions.size())
	_selected_left = -1
	_selected_right = -1
	_matched_pairs = []
	_matched_left = []
	_playing = false
	_locked = false
	_finish_timer = 0.0
	var diff: int = clampi(ctx.difficulty if ctx != null else 0, 0, 2)
	if hud != null:
		hud.configure("Conecta los Fosiles", diff, false, true, false)
		hud.update_stats(_hits, _target_hits, _lives, _max_lives)


func _on_start() -> void:
	if _pair_questions.is_empty():
		_finish_minigame(_build_result(false))
		return
	if instruction_banner != null:
		instruction_banner.show_instructions(
			"Conecta los Fosiles",
			"Pulsa una expresion a la izquierda y su resultado correcto a la derecha para trazar la conexion.",
			"Si necesitas ayuda, pulsa 'Pista' para ver el consejo del par seleccionado."
		)
	else:
		_on_instructions_closed()


func _on_instructions_closed() -> void:
	_playing = true
	_populate_board()
	_begin_question_timer()


func _process(delta: float) -> void:
	if _locked and not _is_finished:
		_finish_timer -= delta
		if _finish_timer <= 0.0:
			_finish_minigame(_build_result(_pending_win))


func _populate_board() -> void:
	_matched_left.clear()
	_right_answers.clear()
	for q: QuestionData in _pair_questions:
		_matched_left.append(false)
		_right_answers.append(q.get_correct_answer_text())
	_shuffle_strings_deterministic(_right_answers)

	for i: int in range(_left_buttons.size()):
		var lb: Button = _left_buttons[i]
		if i < _pair_questions.size():
			lb.text = _pair_questions[i].prompt
			lb.visible = true
			lb.disabled = false
			lb.modulate = Color.WHITE
		else:
			lb.visible = false
			lb.disabled = true

	for j: int in range(_right_buttons.size()):
		var rb: Button = _right_buttons[j]
		if j < _right_answers.size():
			rb.text = _right_answers[j]
			rb.visible = true
			rb.disabled = false
			rb.modulate = Color.WHITE
		else:
			rb.visible = false
			rb.disabled = true

	if hint_label != null:
		hint_label.visible = false
	if feedback_label != null:
		feedback_label.text = "Empareja las %d conexiones." % _pair_questions.size()
	if lines_overlay != null:
		lines_overlay.queue_redraw()


func _on_left_pressed(index: int) -> void:
	if not _playing or _locked or _is_finished:
		return
	if index < 0 or index >= _pair_questions.size() or _matched_left[index]:
		return
	_selected_left = index
	_refresh_selection_highlights()
	_try_evaluate_pair()


func _on_right_pressed(index: int) -> void:
	if not _playing or _locked or _is_finished:
		return
	if index < 0 or index >= _right_answers.size():
		return
	_selected_right = index
	_refresh_selection_highlights()
	_try_evaluate_pair()


func _refresh_selection_highlights() -> void:
	for i: int in range(_pair_questions.size()):
		if _matched_left[i]:
			_left_buttons[i].modulate = COLOR_CORRECT
		elif i == _selected_left:
			_left_buttons[i].modulate = COLOR_AMBER
		else:
			_left_buttons[i].modulate = Color.WHITE
	for j: int in range(_right_answers.size()):
		if _right_buttons[j].disabled:
			_right_buttons[j].modulate = COLOR_CORRECT
		elif j == _selected_right:
			_right_buttons[j].modulate = COLOR_AMBER
		else:
			_right_buttons[j].modulate = Color.WHITE


func _try_evaluate_pair() -> void:
	if _selected_left < 0 or _selected_right < 0:
		return
	var l_idx: int = _selected_left
	var r_idx: int = _selected_right
	var q: QuestionData = _pair_questions[l_idx]
	var chosen_answer: String = _right_answers[r_idx]
	var is_ok: bool = chosen_answer == q.get_correct_answer_text()

	_record_attempt(q, is_ok)
	_begin_question_timer()
	if hud != null:
		hud.update_stats(_hits, _target_hits, _lives, _max_lives)

	_selected_left = -1
	_selected_right = -1

	if is_ok:
		_matched_left[l_idx] = true
		_left_buttons[l_idx].disabled = true
		_right_buttons[r_idx].disabled = true
		_matched_pairs.append({"left": l_idx, "right": r_idx})
		if lines_overlay != null:
			lines_overlay.queue_redraw()
		if feedback_label != null:
			feedback_label.text = "Conexion correcta! %s" % q.explanation
			feedback_label.add_theme_color_override("font_color", COLOR_CORRECT)
		if _hits >= _target_hits:
			_locked = true
			_pending_win = true
			_finish_timer = 0.75
	else:
		if feedback_label != null:
			feedback_label.text = "No coincide. Intenta otra pareja."
			feedback_label.add_theme_color_override("font_color", COLOR_WRONG)
		if _lives <= 0:
			_locked = true
			_pending_win = false
			_finish_timer = 0.85

	_refresh_selection_highlights()


func _on_lines_draw() -> void:
	if lines_overlay == null:
		return
	var origin: Vector2 = lines_overlay.global_position
	for pair: Dictionary in _matched_pairs:
		var li: int = int(pair.get("left", -1))
		var ri: int = int(pair.get("right", -1))
		if li < 0 or li >= _left_buttons.size() or ri < 0 or ri >= _right_buttons.size():
			continue
		var lb: Button = _left_buttons[li]
		var rb: Button = _right_buttons[ri]
		var p1: Vector2 = lb.global_position - origin + Vector2(lb.size.x, lb.size.y * 0.5)
		var p2: Vector2 = rb.global_position - origin + Vector2(0.0, rb.size.y * 0.5)
		lines_overlay.draw_line(p1, p2, COLOR_AMBER, 5.0, true)
		lines_overlay.draw_circle(p1, 6.0, COLOR_CORRECT)
		lines_overlay.draw_circle(p2, 6.0, COLOR_CORRECT)


func _on_hint_requested() -> void:
	var target_idx: int = _selected_left
	if target_idx < 0:
		for i: int in range(_pair_questions.size()):
			if not _matched_left[i]:
				target_idx = i
				break
	if target_idx < 0 or target_idx >= _pair_questions.size():
		return
	var q: QuestionData = _pair_questions[target_idx]
	if hint_label != null and not q.hint.is_empty():
		hint_label.text = "Pista (%s): %s" % [q.prompt, q.hint]
		hint_label.add_theme_color_override("font_color", COLOR_HINT)
		hint_label.visible = true
