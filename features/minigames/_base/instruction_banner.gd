class_name InstructionBanner
extends Control

## Overlay de instrucciones breves presentado por Mia antes de iniciar cada minijuego.

signal start_pressed

@onready var title_label: Label = $Center/Card/VBox/TitleLabel
@onready var description_label: Label = $Center/Card/VBox/DescriptionLabel
@onready var tip_label: Label = $Center/Card/VBox/TipLabel
@onready var start_button: Button = $Center/Card/VBox/StartButton


func _ready() -> void:
	visible = false
	if start_button != null:
		start_button.pressed.connect(_on_start_pressed)


func show_instructions(title: String, description: String, tip: String = "") -> void:
	if title_label != null:
		title_label.text = title
	if description_label != null:
		description_label.text = description
	if tip_label != null:
		tip_label.text = ("Mia: " + tip) if not tip.is_empty() else ""
		tip_label.visible = not tip.is_empty()
	visible = true


func _on_start_pressed() -> void:
	visible = false
	start_pressed.emit()
