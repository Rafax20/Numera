class_name BoardTutorialOverlay
extends Control

## Tutorial breve de 3 pasos presentado por Mia al entrar por primera vez al tablero.

signal tutorial_completed

const STEPS: Array[Dictionary] = [
	{
		"title": "Bienvenido al Valle Prehistorico",
		"body": "Soy Mia, tu guia en Numera. Pulsa 'Lanzar Dado' para tirar el dado 3D y avanzar por el sendero del valle.",
	},
	{
		"title": "Puente de Bifurcacion y Adaptacion",
		"body": "En la casilla 12 llegaras al puente: si aciertas su reto tomaras el atajo corto. La dificultad se ajusta automaticamente a tu ritmo.",
	},
	{
		"title": "Meta y Examen Final",
		"body": "Al alcanzar el Arco del Valle te espera un examen de 5 preguntas. Si aciertas 4 o mas superas el recorrido y ganas monedas.",
	},
]

@onready var step_label: Label = $Center/Card/VBox/StepLabel
@onready var title_label: Label = $Center/Card/VBox/TitleLabel
@onready var body_label: Label = $Center/Card/VBox/BodyLabel
@onready var skip_button: Button = $Center/Card/VBox/ButtonRow/SkipButton
@onready var next_button: Button = $Center/Card/VBox/ButtonRow/NextButton

var _step_index: int = 0


func _ready() -> void:
	visible = false
	if skip_button != null:
		skip_button.pressed.connect(_on_skip_pressed)
	if next_button != null:
		next_button.pressed.connect(_on_next_pressed)


func start_tutorial() -> void:
	_step_index = 0
	_render_step()
	visible = true


func _render_step() -> void:
	var clamped: int = clampi(_step_index, 0, STEPS.size() - 1)
	var data: Dictionary = STEPS[clamped]
	if step_label != null:
		step_label.text = "Mia - Paso %d / %d" % [clamped + 1, STEPS.size()]
	if title_label != null:
		title_label.text = str(data.get("title", ""))
	if body_label != null:
		body_label.text = str(data.get("body", ""))
	if next_button != null:
		next_button.text = "Empezar" if (clamped >= STEPS.size() - 1) else "Siguiente"


func _on_skip_pressed() -> void:
	visible = false
	tutorial_completed.emit()


func _on_next_pressed() -> void:
	_step_index += 1
	if _step_index >= STEPS.size():
		visible = false
		tutorial_completed.emit()
	else:
		_render_step()
