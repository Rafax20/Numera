class_name Dice3D
extends Node3D

## Dado 3D estilizado con 6 caras numeradas y animacion de giro + rebotes.

signal roll_finished(result_value: int)

const FACE_TARGET_ROTATIONS: Dictionary = {
	1: Vector3(0.0, 0.0, 0.0),
	2: Vector3(-90.0, 0.0, 0.0),
	3: Vector3(0.0, 0.0, 90.0),
	4: Vector3(0.0, 0.0, -90.0),
	5: Vector3(90.0, 0.0, 0.0),
	6: Vector3(180.0, 0.0, 0.0),
}

@onready var pivot: Node3D = $Pivot

var _is_rolling: bool = false
var _last_value: int = 1
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	set_face_immediate(1)


func is_rolling() -> bool:
	return _is_rolling


func get_last_value() -> int:
	return _last_value


func set_face_immediate(value: int) -> void:
	var clamped: int = clampi(value, 1, 6)
	_last_value = clamped
	if pivot != null:
		var target: Vector3 = FACE_TARGET_ROTATIONS.get(clamped, Vector3.ZERO) as Vector3
		pivot.rotation_degrees = target
		pivot.position = Vector3.ZERO


func roll(target_value: int = 0) -> void:
	if _is_rolling:
		return
	var result_value: int = target_value
	if result_value < 1 or result_value > 6:
		result_value = _rng.randi_range(1, 6)
	_last_value = result_value

	if pivot == null or not is_inside_tree():
		set_face_immediate(result_value)
		roll_finished.emit(result_value)
		return

	_is_rolling = true
	var base_rot: Vector3 = FACE_TARGET_ROTATIONS.get(result_value, Vector3.ZERO) as Vector3
	var spin_rot: Vector3 = base_rot + Vector3(720.0, 360.0, 720.0)

	var rot_tween: Tween = create_tween()
	rot_tween.tween_property(pivot, "rotation_degrees", spin_rot, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	var bounce_tween: Tween = create_tween()
	bounce_tween.tween_property(pivot, "position:y", 1.85, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	bounce_tween.tween_property(pivot, "position:y", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	bounce_tween.tween_property(pivot, "position:y", 0.75, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	bounce_tween.tween_property(pivot, "position:y", 0.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	bounce_tween.tween_property(pivot, "position:y", 0.22, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	bounce_tween.tween_property(pivot, "position:y", 0.0, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	bounce_tween.finished.connect(_on_roll_tween_finished.bind(result_value, base_rot))


func _on_roll_tween_finished(result_value: int, base_rot: Vector3) -> void:
	if pivot != null:
		pivot.rotation_degrees = base_rot
		pivot.position = Vector3.ZERO
	_is_rolling = false
	roll_finished.emit(result_value)
