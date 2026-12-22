class_name AlbumScene
extends Control

## Album coleccionable lazy-loaded (max. 6 texturas en RAM por pagina visible) + tienda de sobres + logros.

const MAIN_MENU_SCENE: String = "res://features/menu/main_menu.tscn"
const PAGE_SIZE: int = 6
const RARITY_COLORS: Dictionary = {
	"comun": Color(0.79, 0.7, 0.52, 1.0),
	"raro": Color(0.36, 0.88, 0.78, 1.0),
	"epico": Color(1.0, 0.82, 0.4, 1.0),
}

@onready var summary_label: Label = $Margin/Layout/TopBar/Margin/Row/SummaryLabel
@onready var album_tab_button: Button = $Margin/Layout/TopBar/Margin/Row/AlbumTabButton
@onready var achievements_tab_button: Button = $Margin/Layout/TopBar/Margin/Row/AchievementsTabButton
@onready var back_button: Button = $Margin/Layout/TopBar/Margin/Row/BackButton

@onready var album_content: VBoxContainer = $Margin/Layout/AlbumContent
@onready var prev_page_button: Button = $Margin/Layout/AlbumContent/ControlsRow/PrevPageButton
@onready var page_label: Label = $Margin/Layout/AlbumContent/ControlsRow/PageLabel
@onready var next_page_button: Button = $Margin/Layout/AlbumContent/ControlsRow/NextPageButton
@onready var buy_pack_button: Button = $Margin/Layout/AlbumContent/ControlsRow/BuyPackButton
@onready var cards_grid: GridContainer = $Margin/Layout/AlbumContent/CardsGrid
@onready var status_label: Label = $Margin/Layout/AlbumContent/StatusLabel

@onready var achievements_panel: AchievementsPanel = $Margin/Layout/AchievementsPanel
@onready var pack_opening_modal: PackOpeningModal = $PackOpeningModal
@onready var achievement_toast: AchievementToast = $AchievementToast

var _catalog: Array[Dictionary] = []
var _achievements_count: int = 0
var _current_page: int = 0
var _loaded_page_textures: Array[Texture2D] = []
var _active_profile: PlayerProfile = null


func _ready() -> void:
	_catalog = MetagameCatalogService.load_collectibles()
	_achievements_count = MetagameCatalogService.load_achievements().size()
	_active_profile = SessionManager.current_profile
	_connect_signals()
	if album_content != null:
		album_content.visible = true
	if achievements_panel != null:
		achievements_panel.visible = false
	render_for_profile(_active_profile, 0)


func _exit_tree() -> void:
	release_all_textures()


func _connect_signals() -> void:
	if back_button != null:
		back_button.pressed.connect(_on_back_pressed)
	if album_tab_button != null:
		album_tab_button.pressed.connect(func() -> void: _switch_tab("album"))
	if achievements_tab_button != null:
		achievements_tab_button.pressed.connect(func() -> void: _switch_tab("achievements"))
	if prev_page_button != null:
		prev_page_button.pressed.connect(_on_prev_page_pressed)
	if next_page_button != null:
		next_page_button.pressed.connect(_on_next_page_pressed)
	if buy_pack_button != null:
		buy_pack_button.pressed.connect(_on_buy_pack_pressed)
	if pack_opening_modal != null:
		pack_opening_modal.closed.connect(_on_pack_modal_closed)


func get_loaded_texture_count() -> int:
	return _loaded_page_textures.size()


func get_current_page_index() -> int:
	return _current_page


func release_all_textures() -> void:
	_loaded_page_textures.clear()
	if cards_grid != null:
		var children: Array[Node] = cards_grid.get_children()
		for child: Node in children:
			_clear_textures_recursive(child)
			cards_grid.remove_child(child)
			child.free()
	if achievements_panel != null:
		achievements_panel.release_textures()


func _release_page_textures() -> void:
	_loaded_page_textures.clear()
	if cards_grid != null:
		var children: Array[Node] = cards_grid.get_children()
		for child: Node in children:
			_clear_textures_recursive(child)
			cards_grid.remove_child(child)
			child.free()


func _clear_textures_recursive(node: Node) -> void:
	if node is TextureRect:
		(node as TextureRect).texture = null
	for c: Node in node.get_children():
		_clear_textures_recursive(c)


func render_for_profile(profile: PlayerProfile, page_index: int) -> void:
	if _catalog.is_empty():
		_catalog = MetagameCatalogService.load_collectibles()
	if _achievements_count == 0:
		_achievements_count = MetagameCatalogService.load_achievements().size()
	_active_profile = profile
	var page_count: int = MetagameCatalogService.get_page_count(_catalog, PAGE_SIZE)
	_current_page = clampi(page_index, 0, page_count - 1)
	_refresh_summary()
	_render_page(_current_page)


func _refresh_summary() -> void:
	if _active_profile == null:
		return
	if summary_label != null:
		summary_label.text = "%s  |  Monedas: %d  |  Album: %d / %d  |  Logros: %d / %d" % [
			_active_profile.display_name,
			_active_profile.coins,
			_active_profile.collectibles_owned.size(),
			_catalog.size(),
			_active_profile.achievements_owned.size(),
			_achievements_count,
		]
	if buy_pack_button != null:
		buy_pack_button.text = "Comprar Sobre (%d monedas)" % PackShopService.PACK_COST_COINS
		buy_pack_button.disabled = not PackShopService.can_afford_pack(_active_profile)


func _render_page(page_idx: int) -> void:
	_release_page_textures()
	var page_count: int = MetagameCatalogService.get_page_count(_catalog, PAGE_SIZE)
	var items: Array[Dictionary] = MetagameCatalogService.get_page_items(_catalog, page_idx, PAGE_SIZE)
	var group_title: String = str(items[0].get("group_title", "Coleccion")) if not items.is_empty() else "Coleccion"

	if page_label != null:
		page_label.text = "Pagina %d / %d - %s" % [page_idx + 1, page_count, group_title]
	if prev_page_button != null:
		prev_page_button.disabled = (page_idx <= 0)
	if next_page_button != null:
		next_page_button.disabled = (page_idx >= page_count - 1)

	if cards_grid == null:
		return
	var owned: Array[int] = _active_profile.collectibles_owned if _active_profile != null else []

	for entry: Dictionary in items:
		var cid: int = int(entry.get("id", 0))
		var is_owned: bool = owned.has(cid)
		var rarity: String = str(entry.get("rarity", "comun")).to_lower()
		var rarity_color: Color = RARITY_COLORS.get(rarity, Color.WHITE) as Color

		var card: PanelContainer = PanelContainer.new()
		card.custom_minimum_size = Vector2(280, 210)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL

		var vb: VBoxContainer = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 6)
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(vb)

		if is_owned:
			var tex_rect: TextureRect = TextureRect.new()
			tex_rect.custom_minimum_size = Vector2(118, 118)
			tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tex_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var tex_path: String = str(entry.get("texture_path", "")).strip_edges()
			if not tex_path.is_empty() and ResourceLoader.exists(tex_path):
				var tex: Texture2D = load(tex_path) as Texture2D
				if tex != null:
					tex_rect.texture = tex
					_loaded_page_textures.append(tex)
			vb.add_child(tex_rect)

			var name_lbl: Label = Label.new()
			name_lbl.text = "#%02d %s" % [cid, str(entry.get("name", ""))]
			name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name_lbl.add_theme_font_size_override("font_size", 16)
			vb.add_child(name_lbl)

			var rar_lbl: Label = Label.new()
			rar_lbl.text = rarity.capitalize()
			rar_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			rar_lbl.add_theme_font_size_override("font_size", 13)
			rar_lbl.add_theme_color_override("font_color", rarity_color)
			vb.add_child(rar_lbl)
		else:
			# Lamina bloqueada: NO carga textura en RAM.
			var lock_box: ColorRect = ColorRect.new()
			lock_box.custom_minimum_size = Vector2(118, 118)
			lock_box.color = Color(0.06, 0.13, 0.11, 0.85)
			lock_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			var q_lbl: Label = Label.new()
			q_lbl.text = "?"
			q_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			q_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			q_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
			q_lbl.add_theme_font_size_override("font_size", 42)
			q_lbl.add_theme_color_override("font_color", Color(0.45, 0.56, 0.52, 1.0))
			lock_box.add_child(q_lbl)
			vb.add_child(lock_box)

			var hidden_lbl: Label = Label.new()
			hidden_lbl.text = "#%02d Por descubrir" % cid
			hidden_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			hidden_lbl.add_theme_font_size_override("font_size", 15)
			hidden_lbl.add_theme_color_override("font_color", Color(0.62, 0.7, 0.66, 1.0))
			vb.add_child(hidden_lbl)

			var rar_hint: Label = Label.new()
			rar_hint.text = rarity.capitalize()
			rar_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			rar_hint.add_theme_font_size_override("font_size", 13)
			rar_hint.add_theme_color_override("font_color", Color(0.55, 0.62, 0.58, 1.0))
			vb.add_child(rar_hint)

		cards_grid.add_child(card)


func _switch_tab(tab_name: String) -> void:
	var show_album: bool = (tab_name == "album")
	if album_content != null:
		album_content.visible = show_album
	if achievements_panel != null:
		achievements_panel.visible = not show_album
		if show_album:
			achievements_panel.release_textures()
		else:
			_release_page_textures()
			achievements_panel.refresh(_active_profile)
	if show_album and _active_profile != null:
		_render_page(_current_page)


func _on_prev_page_pressed() -> void:
	if _current_page > 0:
		_current_page -= 1
		_render_page(_current_page)


func _on_next_page_pressed() -> void:
	var page_count: int = MetagameCatalogService.get_page_count(_catalog, PAGE_SIZE)
	if _current_page < page_count - 1:
		_current_page += 1
		_render_page(_current_page)


func _on_buy_pack_pressed() -> void:
	if _active_profile == null:
		return
	var result: Dictionary = PackShopService.open_pack(_active_profile, _catalog)
	if not bool(result.get("ok", false)):
		if status_label != null:
			status_label.text = str(result.get("error", "No se pudo abrir el sobre."))
		return

	var new_ids: Array = result.get("new_ids", []) as Array
	if not new_ids.is_empty():
		PersistenceService.add_collectibles(_active_profile, new_ids)
	PersistenceService.save_profile(_active_profile)

	var newly_unlocked: Array[int] = AchievementService.evaluate_unlocks(
		_active_profile,
		_catalog.size(),
		{"event": "pack_opened"}
	)
	var unlocked_now: Array[int] = []
	for ach_id: int in newly_unlocked:
		if PersistenceService.unlock_achievement(_active_profile, ach_id):
			unlocked_now.append(ach_id)
	if not unlocked_now.is_empty() and achievement_toast != null:
		achievement_toast.show_achievements_by_ids(unlocked_now)

	if status_label != null:
		status_label.text = "Sobre abierto! Revisa tus 3 laminas."
	AudioManager.play_sfx("res://assets/audio/sfx/sfx_pack_open.wav")
	_refresh_summary()
	_render_page(_current_page)
	if pack_opening_modal != null:
		pack_opening_modal.show_pack_result(result)


func _on_pack_modal_closed() -> void:
	_refresh_summary()
	_render_page(_current_page)


func _on_back_pressed() -> void:
	release_all_textures()
	SceneRouter.change_scene(MAIN_MENU_SCENE, true)
