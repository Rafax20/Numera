class_name AchievementToast
extends Control

## Notificacion flotante no intrusiva de logros desbloqueados (con cola y limpieza de textura).

@onready var card: PanelContainer = $Card
@onready var icon_rect: TextureRect = $Card/Row/IconRect
@onready var title_label: Label = $Card/Row/Texts/TitleLabel
@onready var desc_label: Label = $Card/Row/Texts/DescLabel

var _queue: Array[Dictionary] = []
var _showing: bool = false
var _timer: float = 0.0
var _display_duration: float = 3.2


func _ready() -> void:
	visible = false
	if card != null:
		card.visible = false


func _exit_tree() -> void:
	_clear_icon()


func show_achievement(entry: Dictionary) -> void:
	if entry.is_empty():
		return
	_queue.append(entry.duplicate(true))
	if not _showing:
		_show_next()


func show_achievements_by_ids(ids: Array[int]) -> void:
	for ach_id: int in ids:
		var entry: Dictionary = MetagameCatalogService.find_achievement_by_id(ach_id)
		if not entry.is_empty():
			show_achievement(entry)


func _process(delta: float) -> void:
	if not _showing:
		return
	_timer -= delta
	if _timer <= 0.0:
		_show_next()


func _show_next() -> void:
	_clear_icon()
	if _queue.is_empty():
		_showing = false
		visible = false
		if card != null:
			card.visible = false
		return

	var next_entry: Dictionary = _queue.pop_front() as Dictionary
	_showing = true
	_timer = _display_duration
	visible = true
	if card != null:
		card.visible = true
	if title_label != null:
		title_label.text = "Logro: " + str(next_entry.get("title", ""))
	if desc_label != null:
		desc_label.text = str(next_entry.get("description", ""))
	var icon_path: String = str(next_entry.get("icon_path", "")).strip_edges()
	if icon_rect != null and not icon_path.is_empty() and ResourceLoader.exists(icon_path):
		icon_rect.texture = load(icon_path) as Texture2D
	AudioManager.play_sfx("res://assets/audio/sfx/sfx_achievement.wav")


func _clear_icon() -> void:
	if icon_rect != null:
		icon_rect.texture = null
