class_name PartyPodiumModal
extends Control

## Podio final del Modo Fiesta con clasificacion, puntos, tiempo promedio y bonos.

signal rematch_pressed
signal menu_pressed

@onready var reason_label: Label = $Center/Card/VBox/ReasonLabel
@onready var standings_box: VBoxContainer = $Center/Card/VBox/StandingsBox
@onready var rematch_button: Button = $Center/Card/VBox/Footer/RematchButton
@onready var menu_button: Button = $Center/Card/VBox/Footer/MenuButton


func _ready() -> void:
	visible = false
	if rematch_button != null:
		rematch_button.pressed.connect(func() -> void:
			visible = false
			rematch_pressed.emit()
		)
	if menu_button != null:
		menu_button.pressed.connect(func() -> void:
			visible = false
			menu_pressed.emit()
		)


func _exit_tree() -> void:
	_clear_rows()


func show_podium(standings: Array[Dictionary], reason_text: String = "Fin del Modo Fiesta") -> void:
	_clear_rows()
	if reason_label != null:
		reason_label.text = reason_text
	if standings_box != null:
		for entry: Dictionary in standings:
			var card: PanelContainer = PanelContainer.new()
			var row: HBoxContainer = HBoxContainer.new()
			row.add_theme_constant_override("separation", 14)
			card.add_child(row)

			var rank: int = int(entry.get("rank", 1))
			var rank_lbl: Label = Label.new()
			rank_lbl.custom_minimum_size = Vector2(56, 0)
			rank_lbl.text = "#%d" % rank
			rank_lbl.add_theme_font_size_override("font_size", 24)
			rank_lbl.add_theme_color_override("font_color", entry.get("token_color", Color.WHITE) as Color)
			row.add_child(rank_lbl)

			var name_lbl: Label = Label.new()
			name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			name_lbl.text = "%s (%s)" % [str(entry.get("display_name", "")), str(entry.get("band_id", ""))]
			name_lbl.add_theme_font_size_override("font_size", 19)
			row.add_child(name_lbl)

			var stats_lbl: Label = Label.new()
			stats_lbl.text = "%d pts  |  Casilla %d  |  %.1fs  |  +%d monedas" % [
				int(entry.get("points", 0)),
				int(entry.get("current_tile", 0)),
				float(entry.get("avg_time_sec", 0.0)),
				int(entry.get("bonus_coins", 0)),
			]
			stats_lbl.add_theme_font_size_override("font_size", 16)
			row.add_child(stats_lbl)

			standings_box.add_child(card)
	visible = true


func _clear_rows() -> void:
	if standings_box == null:
		return
	var children: Array[Node] = standings_box.get_children()
	for child: Node in children:
		standings_box.remove_child(child)
		child.free()
