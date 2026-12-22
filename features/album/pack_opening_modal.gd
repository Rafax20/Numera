class_name PackOpeningModal
extends Control

## Modal que revela las 3 laminas obtenidas en un sobre y libera sus texturas al cerrar.

signal closed

const COLOR_NEW: Color = Color(0.45, 0.92, 0.65, 1.0)
const COLOR_DUP: Color = Color(0.96, 0.77, 0.33, 1.0)

@onready var summary_label: Label = $Center/Card/VBox/SummaryLabel
@onready var cards_row: HBoxContainer = $Center/Card/VBox/CardsRow
@onready var close_button: Button = $Center/Card/VBox/CloseButton

var _loaded_textures: Array[Texture2D] = []


func _ready() -> void:
	visible = false
	if close_button != null:
		close_button.pressed.connect(_on_close_pressed)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		_on_close_pressed()
		get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	_release_textures()


func show_pack_result(pack_result: Dictionary) -> void:
	_release_textures()
	var drawn: Array = pack_result.get("drawn_items", []) as Array
	var refund: int = int(pack_result.get("refund_coins", 0))
	var new_ids: Array = pack_result.get("new_ids", []) as Array

	if summary_label != null:
		var refund_note: String = ("  |  Reembolso por repetidas: +%d monedas" % refund) if refund > 0 else ""
		summary_label.text = "Nuevas: %d  |  Obtenidas: %d%s" % [new_ids.size(), drawn.size(), refund_note]

	if cards_row != null:
		for raw_item: Variant in drawn:
			if not (raw_item is Dictionary):
				continue
			var entry: Dictionary = raw_item as Dictionary
			var is_new: bool = bool(entry.get("is_new", false))
			var card: PanelContainer = PanelContainer.new()
			card.custom_minimum_size = Vector2(210, 290)
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

			var vb: VBoxContainer = VBoxContainer.new()
			vb.add_theme_constant_override("separation", 6)
			card.add_child(vb)

			var badge: Label = Label.new()
			badge.text = "NUEVA!" if is_new else "Repetida (+%d)" % int(entry.get("refund_coins", 5))
			badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			badge.add_theme_font_size_override("font_size", 15)
			badge.add_theme_color_override("font_color", COLOR_NEW if is_new else COLOR_DUP)
			vb.add_child(badge)

			var tex_rect: TextureRect = TextureRect.new()
			tex_rect.custom_minimum_size = Vector2(140, 140)
			tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tex_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var tex_path: String = str(entry.get("texture_path", "")).strip_edges()
			if not tex_path.is_empty() and ResourceLoader.exists(tex_path):
				var tex: Texture2D = load(tex_path) as Texture2D
				if tex != null:
					tex_rect.texture = tex
					_loaded_textures.append(tex)
			vb.add_child(tex_rect)

			var name_lbl: Label = Label.new()
			name_lbl.text = str(entry.get("name", ""))
			name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			name_lbl.add_theme_font_size_override("font_size", 16)
			vb.add_child(name_lbl)

			var rar_lbl: Label = Label.new()
			rar_lbl.text = str(entry.get("rarity", "comun")).capitalize()
			rar_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			rar_lbl.add_theme_font_size_override("font_size", 13)
			rar_lbl.add_theme_color_override("font_color", COLOR_DUP)
			vb.add_child(rar_lbl)

			var desc_lbl: Label = Label.new()
			desc_lbl.text = str(entry.get("description", ""))
			desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			desc_lbl.add_theme_font_size_override("font_size", 12)
			vb.add_child(desc_lbl)

			cards_row.add_child(card)

	visible = true


func _release_textures() -> void:
	_loaded_textures.clear()
	if cards_row != null:
		var children: Array[Node] = cards_row.get_children()
		for child: Node in children:
			cards_row.remove_child(child)
			child.free()


func _on_close_pressed() -> void:
	_release_textures()
	visible = false
	closed.emit()
