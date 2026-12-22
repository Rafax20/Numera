class_name PracticeSelectorModal
extends Control

## Selector data-driven de Banda, Tema, Submodo (solo/acumulativo) y Prueba Diagnostica.

signal selection_confirmed(band_id: String, topic_id: String, mode: String)
signal modal_closed

@onready var card: PanelContainer = $Center/Card
@onready var band_topic_view: VBoxContainer = $Center/Card/VBox/BandTopicView
@onready var bands_row: HBoxContainer = $Center/Card/VBox/BandTopicView/BandsRow
@onready var topics_grid: GridContainer = $Center/Card/VBox/BandTopicView/TopicsGrid
@onready var band_info_label: Label = $Center/Card/VBox/BandTopicView/BandInfoLabel

@onready var mode_view: VBoxContainer = $Center/Card/VBox/ModeView
@onready var mode_title: Label = $Center/Card/VBox/ModeView/ModeTitle
@onready var mode_subtitle: Label = $Center/Card/VBox/ModeView/ModeSubtitle
@onready var solo_button: Button = $Center/Card/VBox/ModeView/ModeButtons/SoloButton
@onready var cumulative_button: Button = $Center/Card/VBox/ModeView/ModeButtons/CumulativeButton
@onready var back_to_topics_button: Button = $Center/Card/VBox/ModeView/BackToTopicsButton

@onready var diag_view: VBoxContainer = $Center/Card/VBox/DiagnosticView
@onready var diag_progress: Label = $Center/Card/VBox/DiagnosticView/DiagProgress
@onready var diag_prompt: Label = $Center/Card/VBox/DiagnosticView/PromptPanel/DiagPrompt
@onready var options_grid: GridContainer = $Center/Card/VBox/DiagnosticView/OptionsGrid
@onready var diag_feedback: Label = $Center/Card/VBox/DiagnosticView/DiagFeedback
@onready var diag_fail_row: HBoxContainer = $Center/Card/VBox/DiagnosticView/FailActions
@onready var review_topic_button: Button = $Center/Card/VBox/DiagnosticView/FailActions/ReviewTopicButton
@onready var retry_diag_button: Button = $Center/Card/VBox/DiagnosticView/FailActions/RetryDiagButton
@onready var cancel_diag_button: Button = $Center/Card/VBox/DiagnosticView/CancelDiagButton

@onready var close_button: Button = $Center/Card/VBox/Footer/CloseButton

var _selected_band_id: String = ""
var _selected_topic_id: String = ""
var _selected_mode: String = "solo"
var _diag_queue: Array[QuestionData] = []
var _diag_index: int = 0
var _diag_failed_topic_id: String = ""
var _diag_locked: bool = false
var _option_buttons: Array[Button] = []


func _ready() -> void:
	visible = false
	modulate.a = 0.0
	_cache_option_buttons()
	_connect_signals()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		hide_modal()
		get_viewport().set_input_as_handled()


func _cache_option_buttons() -> void:
	_option_buttons.clear()
	if options_grid == null:
		return
	for child: Node in options_grid.get_children():
		if child is Button:
			var btn := child as Button
			_option_buttons.append(btn)
			btn.pressed.connect(_on_diag_option_pressed.bind(btn))


func _connect_signals() -> void:
	if solo_button != null:
		solo_button.pressed.connect(func() -> void: _on_mode_selected("solo"))
	if cumulative_button != null:
		cumulative_button.pressed.connect(func() -> void: _on_mode_selected("acumulativo"))
	if back_to_topics_button != null:
		back_to_topics_button.pressed.connect(_show_band_topic_view)
	if review_topic_button != null:
		review_topic_button.pressed.connect(_on_review_failed_topic_pressed)
	if retry_diag_button != null:
		retry_diag_button.pressed.connect(_start_diagnostic)
	if cancel_diag_button != null:
		cancel_diag_button.pressed.connect(_show_band_topic_view)
	if close_button != null:
		close_button.pressed.connect(hide_modal)


func show_modal() -> void:
	var bands: Array[BandDefinition] = ContentRepository.get_bands()
	if bands.is_empty():
		ContentRepository.load_bands_catalog()
		bands = ContentRepository.get_bands()

	var preferred: String = SessionManager.current_profile.active_band_id
	if ContentRepository.get_band(preferred) == null and not bands.is_empty():
		preferred = bands[0].band_id
	_selected_band_id = preferred
	_rebuild_band_buttons()
	_rebuild_topic_buttons()
	_show_band_topic_view()

	visible = true
	if card != null:
		card.pivot_offset = card.size * 0.5
		card.scale = Vector2(0.92, 0.92)
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_SINE)
	if card != null:
		tw.tween_property(card, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func hide_modal() -> void:
	var tw: Tween = create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.15).set_trans(Tween.TRANS_SINE)
	await tw.finished
	visible = false
	modal_closed.emit()


func _show_band_topic_view() -> void:
	if band_topic_view != null:
		band_topic_view.visible = true
	if mode_view != null:
		mode_view.visible = false
	if diag_view != null:
		diag_view.visible = false


func _rebuild_band_buttons() -> void:
	if bands_row == null:
		return
	for child: Node in bands_row.get_children():
		child.queue_free()

	var bands: Array[BandDefinition] = ContentRepository.get_bands()
	for band: BandDefinition in bands:
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 44)
		var active_mark: String = " *" if band.band_id == _selected_band_id else ""
		btn.text = band.display_name + active_mark
		btn.pressed.connect(_on_band_selected.bind(band.band_id))
		bands_row.add_child(btn)


func _on_band_selected(band_id: String) -> void:
	_selected_band_id = band_id
	_rebuild_band_buttons()
	_rebuild_topic_buttons()


func _rebuild_topic_buttons() -> void:
	if topics_grid == null:
		return
	for child: Node in topics_grid.get_children():
		child.queue_free()

	var band: BandDefinition = ContentRepository.get_band(_selected_band_id)
	if band == null:
		if band_info_label != null:
			band_info_label.text = "No hay bandas curriculares cargadas."
		return

	var unlocked: Array[String] = SessionManager.current_profile.get_unlocked_topics_for_band(band.band_id)
	if band_info_label != null:
		band_info_label.text = "Ritmo adaptativo: rapido <= %.1fs | pausa >= %.1fs" % [
			band.fast_threshold_sec,
			band.slow_threshold_sec,
		]

	for topic: Dictionary in band.topics:
		var tid: String = str(topic.get("topic_id", "")).strip_edges().to_lower()
		var tlabel: String = str(topic.get("label", tid.capitalize()))
		var pending: Array[String] = PrerequisiteValidator.get_pending_prerequisites(band, tid, unlocked)
		var suffix: String = " (Listo)" if pending.is_empty() else " (Prueba previa: %d)" % pending.size()
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 52)
		btn.text = tlabel + suffix
		btn.pressed.connect(_on_topic_selected.bind(tid))
		topics_grid.add_child(btn)


func _on_topic_selected(topic_id: String) -> void:
	_selected_topic_id = topic_id
	var band: BandDefinition = ContentRepository.get_band(_selected_band_id)
	if band == null:
		return
	var prereqs: Array[String] = band.get_topic_prerequisites(topic_id)
	var tlabel: String = band.get_topic_label(topic_id)
	if mode_title != null:
		mode_title.text = "Modo para %s" % tlabel
	if cumulative_button != null:
		cumulative_button.visible = not prereqs.is_empty()
	if mode_subtitle != null:
		if prereqs.is_empty():
			mode_subtitle.text = "Este es el tema base de la banda. Puedes comenzar directamente."
		else:
			mode_subtitle.text = "Elige practicar solo %s o combinarlo con sus temas previos." % tlabel

	if band_topic_view != null:
		band_topic_view.visible = false
	if mode_view != null:
		mode_view.visible = true
	if diag_view != null:
		diag_view.visible = false


func _on_mode_selected(mode: String) -> void:
	_selected_mode = mode
	var band: BandDefinition = ContentRepository.get_band(_selected_band_id)
	if band == null:
		return
	ContentRepository.load_band(band.band_id)
	var unlocked: Array[String] = SessionManager.current_profile.get_unlocked_topics_for_band(band.band_id)
	var pending: Array[String] = PrerequisiteValidator.get_pending_prerequisites(band, _selected_topic_id, unlocked)
	if pending.is_empty():
		_confirm_and_close(_selected_band_id, _selected_topic_id, _selected_mode)
		return
	_start_diagnostic()


func _start_diagnostic() -> void:
	var band: BandDefinition = ContentRepository.get_band(_selected_band_id)
	if band == null:
		return
	ContentRepository.load_band(band.band_id)
	var unlocked: Array[String] = SessionManager.current_profile.get_unlocked_topics_for_band(band.band_id)
	var band_pool: Array[QuestionData] = ContentRepository.get_active_questions()
	_diag_queue = PrerequisiteValidator.build_diagnostic_queue(band, _selected_topic_id, unlocked, band_pool)
	_diag_index = 0
	_diag_failed_topic_id = ""
	if _diag_queue.is_empty():
		_confirm_and_close(_selected_band_id, _selected_topic_id, _selected_mode)
		return

	if band_topic_view != null:
		band_topic_view.visible = false
	if mode_view != null:
		mode_view.visible = false
	if diag_view != null:
		diag_view.visible = true
	_show_current_diag_question()


func _show_current_diag_question() -> void:
	_diag_locked = false
	if diag_fail_row != null:
		diag_fail_row.visible = false
	if diag_feedback != null:
		diag_feedback.text = ""

	var band: BandDefinition = ContentRepository.get_band(_selected_band_id)
	var q: QuestionData = _diag_queue[_diag_index]
	var tlabel: String = band.get_topic_label(q.topic_id) if band != null else q.topic_id.capitalize()
	if diag_progress != null:
		diag_progress.text = "Desafio %d de %d: %s" % [_diag_index + 1, _diag_queue.size(), tlabel]
	if diag_prompt != null:
		diag_prompt.text = q.prompt + " = ?"

	var options: Array[String] = q.get_shuffled_options()
	for i: int in range(_option_buttons.size()):
		var btn: Button = _option_buttons[i]
		if i < options.size():
			btn.visible = true
			btn.disabled = false
			btn.text = options[i]
			btn.modulate = Color.WHITE
		else:
			btn.visible = false


func _on_diag_option_pressed(clicked_btn: Button) -> void:
	if _diag_locked or _diag_index >= _diag_queue.size():
		return
	_diag_locked = true
	for btn: Button in _option_buttons:
		btn.disabled = true

	var q: QuestionData = _diag_queue[_diag_index]
	var correct_text: String = q.get_correct_answer_text()
	var is_ok: bool = clicked_btn.text.strip_edges() == correct_text

	if is_ok:
		clicked_btn.modulate = Color(0.45, 0.95, 0.55)
		AudioManager.play_praise()
		SessionManager.mark_topic_unlocked(_selected_band_id, q.topic_id)
		PersistenceService.save_profile(SessionManager.current_profile)
		if diag_feedback != null:
			diag_feedback.text = "Correcto. Avanzando al siguiente reto..."
		await get_tree().create_timer(0.85).timeout
		_diag_index += 1
		if _diag_index >= _diag_queue.size():
			_confirm_and_close(_selected_band_id, _selected_topic_id, _selected_mode)
		else:
			_show_current_diag_question()
		return

	clicked_btn.modulate = Color(0.95, 0.45, 0.45)
	for btn: Button in _option_buttons:
		if btn.text.strip_edges() == correct_text:
			btn.modulate = Color(0.45, 0.95, 0.55)
	AudioManager.play_encouragement()
	_diag_failed_topic_id = q.topic_id
	var band: BandDefinition = ContentRepository.get_band(_selected_band_id)
	var fail_label: String = band.get_topic_label(q.topic_id) if band != null else q.topic_id.capitalize()
	if diag_feedback != null:
		diag_feedback.text = "Respuesta correcta: %s. Pista: %s" % [correct_text, q.hint]
	if review_topic_button != null:
		review_topic_button.text = "Repasar %s" % fail_label
	if diag_fail_row != null:
		diag_fail_row.visible = true


func _on_review_failed_topic_pressed() -> void:
	if _diag_failed_topic_id.is_empty():
		_show_band_topic_view()
		return
	_confirm_and_close(_selected_band_id, _diag_failed_topic_id, "solo")


func _confirm_and_close(band_id: String, topic_id: String, mode: String) -> void:
	selection_confirmed.emit(band_id, topic_id, mode)
	await hide_modal()
