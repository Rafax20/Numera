class_name MinigameHUD
extends PanelContainer

## Barra superior reutilizable para todos los minijuegos de Numera.

signal hint_requested
signal scratchpad_toggled(enabled: bool)

@onready var title_label: Label = $Margin/VBox/TopRow/TitleLabel
@onready var progress_label: Label = $Margin/VBox/TopRow/ProgressLabel
@onready var lives_label: Label = $Margin/VBox/TopRow/LivesLabel
@onready var difficulty_label: Label = $Margin/VBox/TopRow/DifficultyLabel
@onready var scratchpad_button: Button = $Margin/VBox/TopRow/ScratchpadButton
@onready var hint_button: Button = $Margin/VBox/TopRow/HintButton
@onready var timer_bar: ProgressBar = $Margin/VBox/TimerBar


func _ready() -> void:
	if scratchpad_button != null:
		scratchpad_button.toggled.connect(func(pressed: bool) -> void: scratchpad_toggled.emit(pressed))
	if hint_button != null:
		hint_button.pressed.connect(func() -> void: hint_requested.emit())


func configure(
	title: String,
	difficulty: int,
	show_scratchpad: bool = false,
	show_hint: bool = true,
	show_timer: bool = false
) -> void:
	if title_label != null:
		title_label.text = title
	if difficulty_label != null:
		difficulty_label.text = "Nivel: %s" % BoardLogicService.get_difficulty_label(difficulty)
	if scratchpad_button != null:
		scratchpad_button.visible = show_scratchpad
		scratchpad_button.button_pressed = false
	if hint_button != null:
		hint_button.visible = show_hint
		hint_button.disabled = false
	if timer_bar != null:
		timer_bar.visible = show_timer
		timer_bar.value = 100.0


func update_stats(hits: int, target_hits: int, lives: int, max_lives: int) -> void:
	if progress_label != null:
		progress_label.text = "Aciertos: %d / %d" % [hits, target_hits]
	if lives_label != null:
		lives_label.text = "Vidas: %d / %d" % [lives, max_lives]


func set_timer_ratio(ratio: float) -> void:
	if timer_bar != null:
		timer_bar.value = clampf(ratio, 0.0, 1.0) * 100.0


func set_hint_enabled(enabled: bool) -> void:
	if hint_button != null:
		hint_button.disabled = not enabled


func set_scratchpad_pressed(pressed: bool) -> void:
	if scratchpad_button != null and scratchpad_button.button_pressed != pressed:
		scratchpad_button.set_pressed_no_signal(pressed)
