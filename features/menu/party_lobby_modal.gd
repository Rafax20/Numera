class_name PartyLobbyModal
extends Control

## Sala de configuracion para Modo Fiesta (2-4 jugadores locales/asimetricos + estado Steam Lobbies).

signal party_confirmed(config: Dictionary)
signal modal_closed

const ROUND_OPTIONS: Array[int] = [5, 8, 12]

@onready var count_option: OptionButton = $Center/Card/VBox/SettingsRow/CountOption
@onready var rounds_option: OptionButton = $Center/Card/VBox/SettingsRow/RoundsOption
@onready var seed_input: LineEdit = $Center/Card/VBox/SettingsRow/SeedInput
@onready var transport_label: Label = $Center/Card/VBox/TransportPanel/TransportLabel
@onready var slots_box: VBoxContainer = $Center/Card/VBox/SlotsBox
@onready var start_button: Button = $Center/Card/VBox/Footer/StartButton
@onready var cancel_button: Button = $Center/Card/VBox/Footer/CancelButton

var _slot_rows: Array[Dictionary] = []
var _band_ids: Array[String] = []


func _ready() -> void:
	visible = false
	_cache_selectors()
	if count_option != null:
		count_option.item_selected.connect(_on_count_changed)
	if start_button != null:
		start_button.pressed.connect(_on_start_pressed)
	if cancel_button != null:
		cancel_button.pressed.connect(hide_modal)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		hide_modal()
		get_viewport().set_input_as_handled()


func _cache_selectors() -> void:
	if count_option != null and count_option.item_count == 0:
		count_option.add_item("2 Jugadores", 2)
		count_option.add_item("3 Jugadores", 3)
		count_option.add_item("4 Jugadores", 4)
		count_option.select(0)
	if rounds_option != null and rounds_option.item_count == 0:
		for r: int in ROUND_OPTIONS:
			rounds_option.add_item("%d Rondas" % r, r)
		rounds_option.select(0)


func show_modal() -> void:
	if ContentRepository.get_bands().is_empty():
		ContentRepository.load_bands_catalog()
	_band_ids.clear()
	for b: BandDefinition in ContentRepository.get_bands():
		_band_ids.append(b.band_id)
	_build_slot_rows()
	_update_transport_info()
	_apply_slot_visibility()
	visible = true


func hide_modal() -> void:
	visible = false
	modal_closed.emit()


func _update_transport_info() -> void:
	if transport_label == null:
		return
	var st: Dictionary = SteamLobbyAdapter.get_transport_status()
	var fp: String = ContentRepository.get_curriculum_fingerprint()
	if fp.is_empty():
		fp = "local"
	transport_label.text = "%s  |  Huella SHA-256: %s" % [str(st.get("status_text", "")), fp]


func _build_slot_rows() -> void:
	_clear_slot_rows()
	if slots_box == null:
		return
	var default_names: Array[String] = [
		SessionManager.current_profile.display_name if SessionManager.current_profile != null else "Jugador 1",
		"Jugador 2",
		"Jugador 3",
		"Jugador 4",
	]
	for i: int in range(PartyMatchService.MAX_PLAYERS):
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)

		var badge: Label = Label.new()
		badge.custom_minimum_size = Vector2(96, 0)
		badge.text = "J%d (%s)" % [i + 1, PartyMatchService.TOKEN_COLOR_NAMES[i]]
		badge.add_theme_color_override("font_color", PartyMatchService.TOKEN_COLORS[i])
		row.add_child(badge)

		var name_edit: LineEdit = LineEdit.new()
		name_edit.custom_minimum_size = Vector2(180, 38)
		name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_edit.text = default_names[i]
		name_edit.placeholder_text = "Nombre J%d" % (i + 1)
		row.add_child(name_edit)

		var band_opt: OptionButton = OptionButton.new()
		band_opt.custom_minimum_size = Vector2(210, 38)
		for b: BandDefinition in ContentRepository.get_bands():
			band_opt.add_item(b.display_name)
		var def_band_idx: int = mini(i % maxi(1, _band_ids.size()), maxi(0, _band_ids.size() - 1))
		if band_opt.item_count > 0:
			band_opt.select(def_band_idx)
		row.add_child(band_opt)

		var topic_opt: OptionButton = OptionButton.new()
		topic_opt.custom_minimum_size = Vector2(170, 38)
		row.add_child(topic_opt)

		var captured_i: int = i
		band_opt.item_selected.connect(func(sel_idx: int) -> void: _fill_topics_for_slot(captured_i, sel_idx))

		slots_box.add_child(row)
		_slot_rows.append({
			"row": row,
			"name_edit": name_edit,
			"band_opt": band_opt,
			"topic_opt": topic_opt,
		})
		_fill_topics_for_slot(i, def_band_idx)


func _fill_topics_for_slot(slot_idx: int, band_idx: int) -> void:
	if slot_idx < 0 or slot_idx >= _slot_rows.size():
		return
	var topic_opt: OptionButton = _slot_rows[slot_idx]["topic_opt"] as OptionButton
	topic_opt.clear()
	if band_idx < 0 or band_idx >= _band_ids.size():
		return
	var band: BandDefinition = ContentRepository.get_band(_band_ids[band_idx])
	if band == null:
		return
	for t: Dictionary in band.topics:
		var tid: String = str(t.get("topic_id", "")).strip_edges().to_lower()
		topic_opt.add_item(band.get_topic_label(tid))
		topic_opt.set_item_metadata(topic_opt.item_count - 1, tid)
	if topic_opt.item_count > 0:
		topic_opt.select(0)


func _on_count_changed(_idx: int) -> void:
	_apply_slot_visibility()


func _apply_slot_visibility() -> void:
	var count: int = 2
	if count_option != null and count_option.selected >= 0:
		count = count_option.get_item_id(count_option.selected)
	for i: int in range(_slot_rows.size()):
		var row: Control = _slot_rows[i]["row"] as Control
		row.visible = (i < count)


func _on_start_pressed() -> void:
	var count: int = 2
	if count_option != null and count_option.selected >= 0:
		count = count_option.get_item_id(count_option.selected)
	var rounds: int = 5
	if rounds_option != null and rounds_option.selected >= 0:
		rounds = rounds_option.get_item_id(rounds_option.selected)
	var seed_val: int = 0
	if seed_input != null and seed_input.text.strip_edges().is_valid_int():
		seed_val = absi(seed_input.text.strip_edges().to_int())

	var slots: Array[Dictionary] = []
	for i: int in range(count):
		var sr: Dictionary = _slot_rows[i]
		var name_edit: LineEdit = sr["name_edit"] as LineEdit
		var band_opt: OptionButton = sr["band_opt"] as OptionButton
		var topic_opt: OptionButton = sr["topic_opt"] as OptionButton
		var b_id: String = _band_ids[band_opt.selected] if (band_opt.selected >= 0 and band_opt.selected < _band_ids.size()) else "band_1"
		var t_id: String = "suma"
		if topic_opt.selected >= 0:
			t_id = str(topic_opt.get_item_metadata(topic_opt.selected))
		slots.append({
			"display_name": name_edit.text.strip_edges(),
			"band_id": b_id,
			"topic_id": t_id,
			"practice_mode": "solo",
		})

	var cfg: Dictionary = PartyMatchService.create_party_config(slots, rounds, seed_val, "local")
	visible = false
	party_confirmed.emit(cfg)


func _exit_tree() -> void:
	_clear_slot_rows()


func _clear_slot_rows() -> void:
	_slot_rows.clear()
	if slots_box != null:
		var children: Array[Node] = slots_box.get_children()
		for child: Node in children:
			slots_box.remove_child(child)
			child.free()
