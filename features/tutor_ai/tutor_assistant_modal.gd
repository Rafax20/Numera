class_name TutorAssistantModal
extends Control

## Modal del Tutor Mia (modo offline deterministico + estado del proxy IA opcional).

signal closed

@onready var mode_label: Label = $Center/Card/VBox/HeaderRow/ModeLabel
@onready var topic_option: OptionButton = $Center/Card/VBox/TopicRow/TopicOption
@onready var title_label: Label = $Center/Card/VBox/TitleLabel
@onready var steps_box: VBoxContainer = $Center/Card/VBox/Scroll/StepsBox
@onready var tip_label: Label = $Center/Card/VBox/TipLabel
@onready var close_button: Button = $Center/Card/VBox/CloseButton

var _band: BandDefinition = null
var _questions: Array[QuestionData] = []
var _topic_ids: Array[String] = []


func _ready() -> void:
	visible = false
	if close_button != null:
		close_button.pressed.connect(_on_close_pressed)
	if topic_option != null:
		topic_option.item_selected.connect(_on_topic_selected)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		_on_close_pressed()
		get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	_clear_steps()


func show_for_question(q: QuestionData, student_answer: String = "") -> void:
	_update_mode_badge()
	if topic_option != null:
		topic_option.visible = false
	var guidance: Dictionary = TutorService.build_local_guidance(q, student_answer)
	_render_guidance(guidance)
	visible = true


func show_topic_browser(band: BandDefinition, questions: Array[QuestionData]) -> void:
	_band = band
	_questions = questions
	_topic_ids.clear()
	_update_mode_badge()

	if topic_option != null:
		topic_option.clear()
		topic_option.visible = true
		if band != null:
			for entry: Dictionary in band.topics:
				var tid: String = str(entry.get("topic_id", "")).strip_edges().to_lower()
				if not tid.is_empty():
					_topic_ids.append(tid)
					topic_option.add_item(band.get_topic_label(tid))
		if not _topic_ids.is_empty():
			topic_option.select(0)
			_render_topic_by_index(0)
		else:
			_render_guidance(TutorService.build_local_guidance(null))
	visible = true


func _update_mode_badge() -> void:
	if mode_label == null:
		return
	var proxy_ready: bool = TutorService.is_external_proxy_configured(
		AppConfig.tutor_proxy_url,
		AppConfig.offline_only
	)
	if proxy_ready:
		mode_label.text = "Proxy IA Opcional Listo (respaldo offline activo)"
	else:
		mode_label.text = "Modo Offline Deterministico"


func _on_topic_selected(index: int) -> void:
	_render_topic_by_index(index)


func _render_topic_by_index(index: int) -> void:
	if index < 0 or index >= _topic_ids.size():
		return
	var tid: String = _topic_ids[index]
	var t_label: String = _band.get_topic_label(tid) if _band != null else tid.capitalize()
	var samples: Array[QuestionData] = []
	for q: QuestionData in _questions:
		if q != null and q.topic_id == tid:
			samples.append(q)
	_render_guidance(TutorService.build_topic_guide(tid, t_label, samples))


func _render_guidance(guidance: Dictionary) -> void:
	_clear_steps()
	if title_label != null:
		title_label.text = str(guidance.get("title", "Tutor Mia"))
	if steps_box != null:
		var steps: Variant = guidance.get("steps", [])
		if steps is Array:
			for s: Variant in (steps as Array):
				var lbl: Label = Label.new()
				lbl.text = "- " + str(s)
				lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				lbl.add_theme_font_size_override("font_size", 17)
				steps_box.add_child(lbl)
	if tip_label != null:
		var tip_text: String = str(guidance.get("tip", ""))
		tip_label.text = ("Mia: " + tip_text) if not tip_text.is_empty() else ""
		tip_label.visible = not tip_text.is_empty()


func _clear_steps() -> void:
	if steps_box != null:
		var children: Array[Node] = steps_box.get_children()
		for child: Node in children:
			steps_box.remove_child(child)
			child.free()


func _on_close_pressed() -> void:
	_clear_steps()
	visible = false
	closed.emit()
