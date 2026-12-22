class_name Scratchpad
extends Control

## Pizarra borrador 2D reutilizable para hacer calculos a mano alzada.

signal closed

const COLOR_CREAM: Color = Color(0.97, 0.95, 0.89, 1.0)
const COLOR_AMBER: Color = Color(0.96, 0.77, 0.33, 1.0)
const COLOR_EMERALD: Color = Color(0.38, 0.88, 0.65, 1.0)

@onready var draw_canvas: Control = $Panel/VBox/CanvasFrame/DrawCanvas
@onready var cream_button: Button = $Panel/VBox/Toolbar/CreamButton
@onready var amber_button: Button = $Panel/VBox/Toolbar/AmberButton
@onready var emerald_button: Button = $Panel/VBox/Toolbar/EmeraldButton
@onready var undo_button: Button = $Panel/VBox/Toolbar/UndoButton
@onready var clear_button: Button = $Panel/VBox/Toolbar/ClearButton
@onready var close_button: Button = $Panel/VBox/Toolbar/CloseButton

var _strokes: Array[Dictionary] = []
var _active_color: Color = COLOR_CREAM
var _drawing: bool = false


func _ready() -> void:
	visible = false
	if draw_canvas != null:
		draw_canvas.gui_input.connect(_on_canvas_gui_input)
		draw_canvas.draw.connect(_on_canvas_draw)
	if cream_button != null:
		cream_button.pressed.connect(func() -> void: _active_color = COLOR_CREAM)
	if amber_button != null:
		amber_button.pressed.connect(func() -> void: _active_color = COLOR_AMBER)
	if emerald_button != null:
		emerald_button.pressed.connect(func() -> void: _active_color = COLOR_EMERALD)
	if undo_button != null:
		undo_button.pressed.connect(_on_undo_pressed)
	if clear_button != null:
		clear_button.pressed.connect(_on_clear_pressed)
	if close_button != null:
		close_button.pressed.connect(_on_close_pressed)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		_on_close_pressed()
		get_viewport().set_input_as_handled()


func clear_pad() -> void:
	_strokes.clear()
	if draw_canvas != null:
		draw_canvas.queue_redraw()


func _on_canvas_gui_input(event: InputEvent) -> void:
	if draw_canvas == null:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_drawing = true
				var pts: PackedVector2Array = PackedVector2Array([mb.position])
				_strokes.append({"color": _active_color, "points": pts})
				draw_canvas.queue_redraw()
			else:
				_drawing = false
	elif event is InputEventMouseMotion and _drawing and not _strokes.is_empty():
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		var last: Dictionary = _strokes[_strokes.size() - 1]
		var pts: PackedVector2Array = last["points"] as PackedVector2Array
		if pts.is_empty() or pts[pts.size() - 1].distance_to(mm.position) >= 2.5:
			pts.append(mm.position)
			last["points"] = pts
			draw_canvas.queue_redraw()


func _on_canvas_draw() -> void:
	if draw_canvas == null:
		return
	for stroke: Dictionary in _strokes:
		var col: Color = stroke.get("color", COLOR_CREAM) as Color
		var pts: PackedVector2Array = stroke.get("points", PackedVector2Array()) as PackedVector2Array
		if pts.size() == 1:
			draw_canvas.draw_circle(pts[0], 2.5, col)
		elif pts.size() > 1:
			draw_canvas.draw_polyline(pts, col, 3.5, true)


func _on_undo_pressed() -> void:
	if not _strokes.is_empty():
		_strokes.pop_back()
		if draw_canvas != null:
			draw_canvas.queue_redraw()


func _on_clear_pressed() -> void:
	clear_pad()


func _on_close_pressed() -> void:
	visible = false
	closed.emit()
