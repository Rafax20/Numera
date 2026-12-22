class_name ProfileModal
extends Control

## Modal de perfiles locales offline (crear y cambiar jugador sin login obligatorio).

signal profile_selected(profile: PlayerProfile)
signal modal_closed

@onready var card: PanelContainer = $Center/Card
@onready var profiles_list: VBoxContainer = $Center/Card/VBox/Scroll/ProfilesList
@onready var name_input: LineEdit = $Center/Card/VBox/CreateRow/NameInput
@onready var create_button: Button = $Center/Card/VBox/CreateRow/CreateButton
@onready var feedback_label: Label = $Center/Card/VBox/FeedbackLabel
@onready var close_button: Button = $Center/Card/VBox/Footer/CloseButton


func _ready() -> void:
	visible = false
	modulate.a = 0.0
	if create_button != null:
		create_button.pressed.connect(_on_create_pressed)
	if name_input != null:
		name_input.text_submitted.connect(_on_name_submitted)
	if close_button != null:
		close_button.pressed.connect(hide_modal)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		hide_modal()
		get_viewport().set_input_as_handled()


func show_modal() -> void:
	if feedback_label != null:
		feedback_label.text = ""
	if name_input != null:
		name_input.text = ""
	_populate_profiles()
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


func _populate_profiles() -> void:
	if profiles_list == null:
		return
	for child: Node in profiles_list.get_children():
		child.queue_free()

	var entries: Array[Dictionary] = PersistenceService.list_profiles()
	var active_id: String = SessionManager.current_profile.profile_id
	for entry: Dictionary in entries:
		var pid: String = str(entry.get("profile_id", "default"))
		var dname: String = str(entry.get("display_name", "Jugador"))
		var coins: int = int(entry.get("coins", 0))
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 44)
		var tag: String = " [Activo]" if pid == active_id else ""
		btn.text = "%s%s  (%d monedas)" % [dname, tag, coins]
		btn.pressed.connect(_on_profile_button_pressed.bind(pid, dname))
		profiles_list.add_child(btn)


func _on_profile_button_pressed(profile_id: String, display_name: String) -> void:
	var loaded: PlayerProfile = PersistenceService.load_profile(profile_id, display_name)
	PersistenceService.save_last_profile_id(loaded.profile_id)
	SessionManager.start_local_session(loaded)
	profile_selected.emit(loaded)
	hide_modal()


func _on_name_submitted(_text: String) -> void:
	_on_create_pressed()


func _on_create_pressed() -> void:
	if name_input == null:
		return
	var clean_name: String = name_input.text.strip_edges()
	if clean_name.length() < 2:
		if feedback_label != null:
			feedback_label.text = "Escribe un nombre de al menos 2 caracteres."
		return
	var regex := RegEx.new()
	regex.compile("[^a-z0-9_-]")
	var new_id: String = regex.sub(clean_name.to_lower().replace(" ", "_"), "_", true)
	if new_id.is_empty():
		new_id = "player_%d" % int(Time.get_unix_time_from_system())

	var profile: PlayerProfile = PlayerProfile.create_default(new_id, clean_name)
	PersistenceService.save_profile(profile)
	PersistenceService.save_last_profile_id(profile.profile_id)
	SessionManager.start_local_session(profile)
	profile_selected.emit(profile)
	hide_modal()
