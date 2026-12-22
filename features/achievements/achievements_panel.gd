class_name AchievementsPanel
extends Control

## Vitrina de logros con mapeo 1:1 a Steamworks y liberacion limpia de iconos.

const COLOR_UNLOCKED: Color = Color(0.45, 0.92, 0.65, 1.0)
const COLOR_LOCKED: Color = Color(0.62, 0.68, 0.66, 1.0)

@onready var summary_label: Label = $VBox/SummaryLabel
@onready var items_list: VBoxContainer = $VBox/Scroll/ItemsList

var _loaded_icons: Array[Texture2D] = []
var _catalog: Array[Dictionary] = []


func _ready() -> void:
	_catalog = MetagameCatalogService.load_achievements()


func _exit_tree() -> void:
	release_textures()


func refresh(profile: PlayerProfile) -> void:
	if _catalog.is_empty():
		_catalog = MetagameCatalogService.load_achievements()
	release_textures()

	var owned: Array[int] = profile.achievements_owned if profile != null else []
	var unlocked_count: int = 0
	for entry: Dictionary in _catalog:
		if owned.has(int(entry.get("id", -1))):
			unlocked_count += 1

	if summary_label != null:
		summary_label.text = "Logros desbloqueados: %d / %d" % [unlocked_count, _catalog.size()]

	if items_list == null:
		return

	for entry: Dictionary in _catalog:
		var aid: int = int(entry.get("id", -1))
		var is_unlocked: bool = owned.has(aid)
		var card: PanelContainer = PanelContainer.new()
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		card.add_child(row)

		var icon_rect: TextureRect = TextureRect.new()
		icon_rect.custom_minimum_size = Vector2(64, 64)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if is_unlocked:
			var icon_path: String = str(entry.get("icon_path", "")).strip_edges()
			if not icon_path.is_empty() and ResourceLoader.exists(icon_path):
				var tex: Texture2D = load(icon_path) as Texture2D
				if tex != null:
					icon_rect.texture = tex
					_loaded_icons.append(tex)
		else:
			icon_rect.modulate = Color(0.3, 0.35, 0.33, 0.6)
		row.add_child(icon_rect)

		var texts: VBoxContainer = VBoxContainer.new()
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		texts.add_theme_constant_override("separation", 4)
		row.add_child(texts)

		var title_lbl: Label = Label.new()
		title_lbl.text = str(entry.get("title", "Logro"))
		title_lbl.add_theme_font_size_override("font_size", 19)
		title_lbl.add_theme_color_override("font_color", COLOR_UNLOCKED if is_unlocked else COLOR_LOCKED)
		texts.add_child(title_lbl)

		var desc_lbl: Label = Label.new()
		desc_lbl.text = str(entry.get("description", ""))
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", 15)
		texts.add_child(desc_lbl)

		var api_lbl: Label = Label.new()
		api_lbl.text = "ID Steam: %s" % str(entry.get("steam_api_name", ""))
		api_lbl.add_theme_font_size_override("font_size", 13)
		api_lbl.add_theme_color_override("font_color", Color(0.7, 0.78, 0.74, 1.0))
		texts.add_child(api_lbl)

		var status_lbl: Label = Label.new()
		status_lbl.text = "DESBLOQUEADO" if is_unlocked else "BLOQUEADO"
		status_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		status_lbl.add_theme_font_size_override("font_size", 15)
		status_lbl.add_theme_color_override("font_color", COLOR_UNLOCKED if is_unlocked else COLOR_LOCKED)
		row.add_child(status_lbl)

		items_list.add_child(card)


func release_textures() -> void:
	_loaded_icons.clear()
	if items_list != null:
		var children: Array[Node] = items_list.get_children()
		for child: Node in children:
			items_list.remove_child(child)
			child.free()
