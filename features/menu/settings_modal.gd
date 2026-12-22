class_name SettingsModal
extends Control

## Modal de ajustes de audio (4 buses) y pantalla (resolucion y pantalla completa).

signal modal_closed

@onready var card: PanelContainer = $Center/Card
@onready var master_slider: HSlider = $Center/Card/VBox/AudioGrid/MasterSlider
@onready var master_value: Label = $Center/Card/VBox/AudioGrid/MasterValue
@onready var music_slider: HSlider = $Center/Card/VBox/AudioGrid/MusicSlider
@onready var music_value: Label = $Center/Card/VBox/AudioGrid/MusicValue
@onready var voice_slider: HSlider = $Center/Card/VBox/AudioGrid/VoiceSlider
@onready var voice_value: Label = $Center/Card/VBox/AudioGrid/VoiceValue
@onready var sfx_slider: HSlider = $Center/Card/VBox/AudioGrid/SfxSlider
@onready var sfx_value: Label = $Center/Card/VBox/AudioGrid/SfxValue
@onready var fullscreen_check: CheckButton = $Center/Card/VBox/DisplayRow/FullscreenCheck
@onready var resolution_option: OptionButton = $Center/Card/VBox/DisplayRow/ResolutionOption
@onready var close_button: Button = $Center/Card/VBox/Footer/CloseButton

var _syncing: bool = false


func _ready() -> void:
	visible = false
	modulate.a = 0.0
	_setup_resolutions()
	_connect_signals()
	_sync_from_services()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		hide_modal()
		get_viewport().set_input_as_handled()


func _setup_resolutions() -> void:
	if resolution_option == null:
		return
	resolution_option.clear()
	var labels: Array[String] = DisplaySettingsService.get_resolution_labels()
	for i: int in range(labels.size()):
		resolution_option.add_item(labels[i], i)
	if AppConfig.is_web_build():
		resolution_option.disabled = true
		if fullscreen_check != null:
			fullscreen_check.disabled = true


func _connect_signals() -> void:
	if master_slider != null:
		master_slider.value_changed.connect(func(v: float) -> void: _on_bus_slider_changed("Master", v, master_value))
	if music_slider != null:
		music_slider.value_changed.connect(func(v: float) -> void: _on_bus_slider_changed("Music", v, music_value))
	if voice_slider != null:
		voice_slider.value_changed.connect(func(v: float) -> void: _on_bus_slider_changed("Voice", v, voice_value))
	if sfx_slider != null:
		sfx_slider.value_changed.connect(func(v: float) -> void: _on_bus_slider_changed("SFX", v, sfx_value))
	if fullscreen_check != null:
		fullscreen_check.toggled.connect(_on_display_changed)
	if resolution_option != null:
		resolution_option.item_selected.connect(_on_resolution_selected)
	if close_button != null:
		close_button.pressed.connect(hide_modal)


func _sync_from_services() -> void:
	_syncing = true
	_set_slider_ui(master_slider, master_value, AudioManager.get_bus_volume("Master"))
	_set_slider_ui(music_slider, music_value, AudioManager.get_bus_volume("Music"))
	_set_slider_ui(voice_slider, voice_value, AudioManager.get_bus_volume("Voice"))
	_set_slider_ui(sfx_slider, sfx_value, AudioManager.get_bus_volume("SFX"))

	var disp: Dictionary = DisplaySettingsService.load_settings()
	if fullscreen_check != null:
		fullscreen_check.button_pressed = bool(disp.get("fullscreen", false))
	if resolution_option != null:
		resolution_option.selected = int(disp.get("resolution_index", 0))
	_syncing = false


func _set_slider_ui(slider: HSlider, lbl: Label, value: float) -> void:
	if slider != null:
		slider.value = value
	if lbl != null:
		lbl.text = "%d%%" % int(round(value * 100.0))


func _on_bus_slider_changed(bus_name: String, value: float, lbl: Label) -> void:
	if lbl != null:
		lbl.text = "%d%%" % int(round(value * 100.0))
	if _syncing:
		return
	AudioManager.set_bus_volume(bus_name, value, true)


func _on_display_changed(_pressed: bool) -> void:
	if _syncing:
		return
	_save_and_apply_display()


func _on_resolution_selected(_index: int) -> void:
	if _syncing:
		return
	_save_and_apply_display()


func _save_and_apply_display() -> void:
	var is_full: bool = fullscreen_check.button_pressed if fullscreen_check != null else false
	var res_idx: int = resolution_option.selected if resolution_option != null else 0
	DisplaySettingsService.save_settings(is_full, res_idx)
	DisplaySettingsService.apply_settings(is_full, res_idx)


func show_modal() -> void:
	_sync_from_services()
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
