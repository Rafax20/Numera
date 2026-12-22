class_name LabBuilderMinigame
extends MinigameBase

## Arquetipo 6: Laboratorio guiado en 2 etapas para proporcionalidad / regla de tres.

const COLOR_CORRECT: Color = Color(0.45, 0.92, 0.65, 1.0)
const COLOR_WRONG: Color = Color(0.98, 0.48, 0.44, 1.0)
const COLOR_HINT: Color = Color(0.96, 0.82, 0.42, 1.0)

@onready var hud: MinigameHUD = $VBox/MinigameHUD
@onready var stage_label: Label = $VBox/LabCard/LabVBox/StageLabel
@onready var prompt_label: Label = $VBox/LabCard/LabVBox/PromptLabel
@onready var ratio_panel: PanelContainer = $VBox/LabCard/LabVBox/RatioPanel
@onready var ratio_label: Label = $VBox/LabCard/LabVBox/RatioPanel/RatioLabel
@onready var step_question_label: Label = $VBox/LabCard/LabVBox/StepQuestionLabel
@onready var hint_label: Label = $VBox/LabCard/LabVBox/HintLabel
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
var _is_two_stage: bool = false
var _stage: int = 1
var _unit_value: int = 0
var _a1: int = 1
var _b1: int = 1
var _a2: int = 1
var _unit_a: String = "unidades"
var _unit_b: String = "piezas"
var _pending_action: String = "next_question"


func _ready() -> void:
	_cache_buttons()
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
		hud.configure("Laboratorio de Proporciones", diff, true, true, false)
		hud.update_stats(_hits, _target_hits, _lives, _max_lives)


func _on_start() -> void:
	if _questions.is_empty():
		_finish_minigame(_build_result(false))
		return
	if instruction_banner != null:
		instruction_banner.show_instructions(
			"Laboratorio de Proporciones",
			"Resuelve el problema por etapas: primero encuentra el valor de 1 unidad y luego escala a la cantidad pedida.",
			"Usa la Pizarra para anotar tus divisiones y multiplicaciones."
		)
	else:
		_on_instructions_closed()


func _on_instructions_closed() -> void:
	_playing = true
	_load_question()


func _process(delta: float) -> void:
	if _locked and _playing and not _is_finished:
		_advance_timer -= delta
		if _advance_timer <= 0.0:
			_handle_pending_action()


func _load_question() -> void:
	if _q_index >= _questions.size():
		_finish_minigame(_build_result(_hits >= _target_hits))
		return
	var q: QuestionData = _questions[_q_index]
	_locked = false
	_begin_question_timer()
	_is_two_stage = false

	var meta: Dictionary = q.metadata
	if meta.has("a1") and meta.has("b1") and meta.has("a2"):
		_a1 = int(meta.get("a1", 0))
		_b1 = int(meta.get("b1", 0))
		_a2 = int(meta.get("a2", 0))
		_unit_a = str(meta.get("unit_a", "unidades"))
		_unit_b = str(meta.get("unit_b", "piezas"))
		if _a1 > 0 and _b1 > 0 and _a2 > 0 and (_b1 % _a1 == 0):
			_unit_value = int(_b1 / _a1)
			_is_two_stage = true

	_stage = 1 if _is_two_stage else 2
	_render_stage()


func _render_stage() -> void:
	var q: QuestionData = _questions[_q_index]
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

	var options: Array[String] = []
	if _is_two_stage and _stage == 1:
		if stage_label != null:
			stage_label.text = "Reto %d / %d  -  Etapa 1 de 2: Valor Unitario" % [_q_index + 1, _questions.size()]
		if ratio_panel != null:
			ratio_panel.visible = true
		if ratio_label != null:
			ratio_label.text = "%d %s -> %d %s    |    1 %s -> ?    |    %d %s -> ?" % [_a1, _unit_a, _b1, _unit_b, _unit_a, _a2, _unit_a]
		if step_question_label != null:
			step_question_label.text = "Cuantos %s corresponden a 1 de %s? (%d / %d)" % [_unit_b, _unit_a, _b1, _a1]
		options = _build_unit_options(_unit_value)
	else:
		if _is_two_stage:
			if stage_label != null:
				stage_label.text = "Reto %d / %d  -  Etapa 2 de 2: Escalado Final" % [_q_index + 1, _questions.size()]
			if ratio_panel != null:
				ratio_panel.visible = true
			if ratio_label != null:
				ratio_label.text = "%d %s -> %d %s    |    1 %s -> %d    |    %d %s -> ?" % [_a1, _unit_a, _b1, _unit_b, _unit_a, _unit_value, _a2, _unit_a]
			if step_question_label != null:
				step_question_label.text = "Ahora calcula el total para %d %s (%d x %d):" % [_a2, _unit_a, _unit_value, _a2]
		else:
			if stage_label != null:
				stage_label.text = "Reto %d / %d  -  Ensamblaje Directo" % [_q_index + 1, _questions.size()]
			if ratio_panel != null:
				ratio_panel.visible = false
			if step_question_label != null:
				step_question_label.text = "Selecciona el valor correcto para completar el modulo:"
		options = _get_shuffled_options(q)

	for i: int in range(_option_buttons.size()):
		var btn: Button = _option_buttons[i]
		if i < options.size():
			btn.text = options[i]
			btn.visible = true
			btn.disabled = false
		else:
			btn.visible = false
			btn.disabled = true


func _build_unit_options(unit_val: int) -> Array[String]:
	var opts: Array[String] = [str(unit_val)]
	var deltas: Array[int] = [1, -1, 2, -2, 3, 4]
	for d: int in deltas:
		if opts.size() >= 4:
			break
		var cand: int = unit_val + d
		if cand > 0 and not opts.has(str(cand)):
			opts.append(str(cand))
	_shuffle_strings_deterministic(opts)
	return opts


func _on_hint_requested() -> void:
	if _q_index >= _questions.size():
		return
	var q: QuestionData = _questions[_q_index]
	if hint_label != null:
		if _is_two_stage and _stage == 1:
			hint_label.text = "Pista: Divide %d entre %d para hallar el valor de 1." % [_b1, _a1]
		elif not q.hint.is_empty():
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
	var chosen: String = _option_buttons[button_index].text.strip_edges()
	var q: QuestionData = _questions[_q_index]

	for b: Button in _option_buttons:
		b.disabled = true

	if _is_two_stage and _stage == 1:
		var ok_step1: bool = chosen == str(_unit_value)
		_locked = true
		_advance_timer = 0.95
		if ok_step1:
			_pending_action = "stage_2"
			if feedback_label != null:
				feedback_label.text = "Etapa 1 lista! Cada unidad vale %d." % _unit_value
				feedback_label.add_theme_color_override("font_color", COLOR_CORRECT)
		else:
			_mistakes += 1
			_lives = maxi(0, _lives - 1)
			if hud != null:
				hud.update_stats(_hits, _target_hits, _lives, _max_lives)
			if _lives <= 0:
				_pending_action = "lose"
			else:
				_pending_action = "retry_stage_1"
			if feedback_label != null:
				feedback_label.text = "Revisa la division: %d / %d. Intentalo de nuevo." % [_b1, _a1]
				feedback_label.add_theme_color_override("font_color", COLOR_WRONG)
		return

	# Etapa final (o modo directo)
	var correct: String = q.get_correct_answer_text()
	var is_ok: bool = chosen == correct
	_record_attempt(q, is_ok)
	if hud != null:
		hud.update_stats(_hits, _target_hits, _lives, _max_lives)
		hud.set_hint_enabled(false)

	_locked = true
	_advance_timer = 0.95
	_pending_action = "next_question"
	if feedback_label != null:
		if is_ok:
			feedback_label.text = "Modulo completado! %s" % q.explanation
			feedback_label.add_theme_color_override("font_color", COLOR_CORRECT)
		else:
			feedback_label.text = "Era %s. %s" % [correct, q.explanation]
			feedback_label.add_theme_color_override("font_color", COLOR_WRONG)


func _handle_pending_action() -> void:
	match _pending_action:
		"stage_2":
			_locked = false
			_stage = 2
			_render_stage()
		"retry_stage_1":
			_locked = false
			_render_stage()
		"lose":
			_finish_minigame(_build_result(false))
		_:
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
			_load_question()
