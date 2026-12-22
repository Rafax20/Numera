class_name TutorialsScene
extends Control

## Centro offline de guias interactivas y acceso directo al Tutor Mia.

const MAIN_MENU_SCENE: String = "res://features/menu/main_menu.tscn"
const COLOR_CORRECT: Color = Color(0.45, 0.92, 0.65, 1.0)
const COLOR_WRONG: Color = Color(0.98, 0.48, 0.44, 1.0)

@onready var tutor_button: Button = $Margin/Layout/TopBar/Margin/Row/TutorButton
@onready var back_button: Button = $Margin/Layout/TopBar/Margin/Row/BackButton
@onready var tutorials_list: VBoxContainer = $Margin/Layout/ContentRow/Sidebar/Scroll/TutorialsList

@onready var detail_title: Label = $Margin/Layout/ContentRow/DetailCard/VBox/DetailTitle
@onready var detail_summary: Label = $Margin/Layout/ContentRow/DetailCard/VBox/DetailSummary
@onready var steps_box: VBoxContainer = $Margin/Layout/ContentRow/DetailCard/VBox/StepsScroll/StepsBox
@onready var tip_label: Label = $Margin/Layout/ContentRow/DetailCard/VBox/TipLabel

@onready var check_prompt: Label = $Margin/Layout/ContentRow/DetailCard/VBox/CheckCard/VBox/CheckPrompt
@onready var check_options: GridContainer = $Margin/Layout/ContentRow/DetailCard/VBox/CheckCard/VBox/CheckOptions
@onready var check_feedback: Label = $Margin/Layout/ContentRow/DetailCard/VBox/CheckCard/VBox/CheckFeedback

@onready var tutor_modal: TutorAssistantModal = $TutorAssistantModal

var _tutorials: Array[Dictionary] = []
var _active_index: int = 0
var _active_band: BandDefinition = null
var _active_questions: Array[QuestionData] = []


func _ready() -> void:
	if tutor_button != null:
		tutor_button.pressed.connect(_on_tutor_pressed)
	if back_button != null:
		back_button.pressed.connect(_on_back_pressed)

	_load_catalog_for_active_band()
	_rebuild_sidebar()
	if not _tutorials.is_empty():
		_select_tutorial(0)


func _exit_tree() -> void:
	_clear_container(tutorials_list)
	_clear_container(steps_box)
	_clear_container(check_options)


func _load_catalog_for_active_band() -> void:
	_tutorials = TutorialCatalogService.get_core_tutorials()
	var profile: PlayerProfile = SessionManager.current_profile
	var band_id: String = profile.active_band_id if profile != null else "band_1"
	if ContentRepository.get_bands().is_empty():
		ContentRepository.load_bands_catalog()
	_active_band = ContentRepository.get_band(band_id)
	if _active_band != null:
		if ContentRepository.get_active_band_id() != band_id:
			ContentRepository.load_band(band_id)
		_active_questions = ContentRepository.get_active_questions()
		var topic_guides: Array[Dictionary] = TutorialCatalogService.build_topic_tutorials(_active_band, _active_questions)
		for g: Dictionary in topic_guides:
			_tutorials.append(g)


func _rebuild_sidebar() -> void:
	_clear_container(tutorials_list)
	if tutorials_list == null:
		return
	for i: int in range(_tutorials.size()):
		var entry: Dictionary = _tutorials[i]
		var btn: Button = Button.new()
		btn.text = str(entry.get("title", "Guia"))
		btn.custom_minimum_size = Vector2(0, 44)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.clip_text = true
		var idx: int = i
		btn.pressed.connect(func() -> void: _select_tutorial(idx))
		tutorials_list.add_child(btn)


func _select_tutorial(index: int) -> void:
	if index < 0 or index >= _tutorials.size():
		return
	_active_index = index
	var entry: Dictionary = _tutorials[index]
	if detail_title != null:
		detail_title.text = str(entry.get("title", ""))
	if detail_summary != null:
		detail_summary.text = str(entry.get("summary", ""))
	if tip_label != null:
		tip_label.text = "Mia: " + str(entry.get("tip", ""))

	_clear_container(steps_box)
	if steps_box != null:
		var steps: Variant = entry.get("steps", [])
		if steps is Array:
			var arr: Array = steps as Array
			for s_idx: int in range(arr.size()):
				var lbl: Label = Label.new()
				lbl.text = "%d. %s" % [s_idx + 1, str(arr[s_idx])]
				lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				lbl.add_theme_font_size_override("font_size", 17)
				steps_box.add_child(lbl)

	_render_check_question(entry.get("check_question", {}) as Dictionary)


func _render_check_question(cq: Dictionary) -> void:
	_clear_container(check_options)
	if check_feedback != null:
		check_feedback.text = ""
	if check_prompt != null:
		check_prompt.text = str(cq.get("prompt", ""))
	if check_options == null:
		return
	var correct: String = str(cq.get("correct", ""))
	var explanation: String = str(cq.get("explanation", ""))
	var options: Variant = cq.get("options", [])
	if options is Array:
		for raw_opt: Variant in (options as Array):
			var opt_text: String = str(raw_opt)
			var btn: Button = Button.new()
			btn.text = opt_text
			btn.custom_minimum_size = Vector2(200, 42)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.pressed.connect(func() -> void: _on_check_answered(opt_text, correct, explanation))
			check_options.add_child(btn)


func _on_check_answered(selected: String, correct: String, explanation: String) -> void:
	if check_feedback == null:
		return
	if selected == correct:
		check_feedback.text = "Correcto! %s" % explanation
		check_feedback.add_theme_color_override("font_color", COLOR_CORRECT)
	else:
		check_feedback.text = "Era '%s'. %s" % [correct, explanation]
		check_feedback.add_theme_color_override("font_color", COLOR_WRONG)


func _on_tutor_pressed() -> void:
	if tutor_modal != null:
		tutor_modal.show_topic_browser(_active_band, _active_questions)


func _on_back_pressed() -> void:
	SceneRouter.change_scene(MAIN_MENU_SCENE, true)


func _clear_container(container: Node) -> void:
	if container == null:
		return
	var children: Array[Node] = container.get_children()
	for child: Node in children:
		container.remove_child(child)
		child.free()
