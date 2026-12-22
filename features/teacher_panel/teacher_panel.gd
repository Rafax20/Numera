class_name TeacherPanel
extends Control

## Panel Docente y de Progreso dinamico (KPIs, grafico por tema, arbol diagnostico y export CSV).

const MAIN_MENU_SCENE: String = "res://features/menu/main_menu.tscn"
const COLOR_GOOD: Color = Color(0.45, 0.92, 0.65, 1.0)
const COLOR_MID: Color = Color(0.96, 0.77, 0.33, 1.0)
const COLOR_LOW: Color = Color(0.98, 0.48, 0.44, 1.0)

@onready var profile_option: OptionButton = $Margin/Layout/TopBar/Margin/Row/ProfileOption
@onready var band_option: OptionButton = $Margin/Layout/TopBar/Margin/Row/BandOption
@onready var export_button: Button = $Margin/Layout/TopBar/Margin/Row/ExportButton
@onready var back_button: Button = $Margin/Layout/TopBar/Margin/Row/BackButton

@onready var kpi_attempts: Label = $Margin/Layout/KpiRow/AttemptsCard/VBox/Value
@onready var kpi_accuracy: Label = $Margin/Layout/KpiRow/AccuracyCard/VBox/Value
@onready var kpi_time: Label = $Margin/Layout/KpiRow/TimeCard/VBox/Value
@onready var kpi_meta: Label = $Margin/Layout/KpiRow/MetaCard/VBox/Value

@onready var topic_chart: TopicChart = $Margin/Layout/MidRow/ChartCard/VBox/TopicChart
@onready var diag_title: Label = $Margin/Layout/MidRow/DiagCard/VBox/DiagTitle
@onready var diag_level: Label = $Margin/Layout/MidRow/DiagCard/VBox/DiagLevel
@onready var diag_body: Label = $Margin/Layout/MidRow/DiagCard/VBox/DiagBody
@onready var diag_rec: Label = $Margin/Layout/MidRow/DiagCard/VBox/DiagRec
@onready var weak_label: Label = $Margin/Layout/MidRow/DiagCard/VBox/WeakLabel

@onready var table_list: VBoxContainer = $Margin/Layout/TableCard/VBox/Scroll/TableList
@onready var status_label: Label = $Margin/Layout/StatusLabel

var _profile_ids: Array[String] = []
var _band_filters: Array[String] = []
var _active_profile: PlayerProfile = null
var _last_report: Dictionary = {}


func _ready() -> void:
	if ContentRepository.get_bands().is_empty():
		ContentRepository.load_bands_catalog()
	_populate_profile_selector()
	_populate_band_selector()
	if profile_option != null:
		profile_option.item_selected.connect(_on_filter_changed)
	if band_option != null:
		band_option.item_selected.connect(_on_filter_changed)
	if export_button != null:
		export_button.pressed.connect(_on_export_pressed)
	if back_button != null:
		back_button.pressed.connect(_on_back_pressed)
	_refresh_report()


func _exit_tree() -> void:
	_clear_table()


func _populate_profile_selector() -> void:
	_profile_ids.clear()
	if profile_option == null:
		return
	profile_option.clear()
	var entries: Array[Dictionary] = PersistenceService.list_profiles()
	var current_id: String = SessionManager.current_profile.profile_id if SessionManager.current_profile != null else "default"
	var select_idx: int = 0
	for i: int in range(entries.size()):
		var e: Dictionary = entries[i]
		var pid: String = str(e.get("profile_id", "default"))
		var dname: String = str(e.get("display_name", pid))
		_profile_ids.append(pid)
		profile_option.add_item("%s (%s)" % [dname, pid])
		if pid == current_id:
			select_idx = i
	if not _profile_ids.is_empty():
		profile_option.select(select_idx)


func _populate_band_selector() -> void:
	_band_filters.clear()
	if band_option == null:
		return
	band_option.clear()
	_band_filters.append("")
	band_option.add_item("Todas las bandas")
	for b: BandDefinition in ContentRepository.get_bands():
		_band_filters.append(b.band_id)
		band_option.add_item(b.display_name)
	band_option.select(0)


func _build_topic_labels_map() -> Dictionary:
	var labels: Dictionary = {}
	for b: BandDefinition in ContentRepository.get_bands():
		var b_map: Dictionary = b.get_topic_labels_map()
		for k: Variant in b_map.keys():
			labels[str(k)] = str(b_map[k])
	return labels


func _on_filter_changed(_idx: int) -> void:
	_refresh_report()


func _refresh_report() -> void:
	var p_idx: int = profile_option.selected if profile_option != null else 0
	var b_idx: int = band_option.selected if band_option != null else 0
	var pid: String = _profile_ids[p_idx] if (p_idx >= 0 and p_idx < _profile_ids.size()) else "default"
	var b_filter: String = _band_filters[b_idx] if (b_idx >= 0 and b_idx < _band_filters.size()) else ""

	_active_profile = PersistenceService.load_profile(pid, "Jugador")
	_last_report = AnalyticsService.build_profile_report(_active_profile, _build_topic_labels_map(), b_filter)

	if kpi_attempts != null:
		kpi_attempts.text = str(int(_last_report.get("total_attempts", 0)))
	if kpi_accuracy != null:
		kpi_accuracy.text = "%.1f%%" % float(_last_report.get("accuracy_pct", 0.0))
	if kpi_time != null:
		kpi_time.text = "%.1fs" % float(_last_report.get("avg_time_sec", 0.0))
	if kpi_meta != null:
		kpi_meta.text = "%d / %d / %d" % [
			int(_last_report.get("coins", 0)),
			int(_last_report.get("collectibles_count", 0)),
			int(_last_report.get("achievements_count", 0)),
		]

	var rows: Array[Dictionary] = []
	var raw_rows: Variant = _last_report.get("per_topic_rows", [])
	if raw_rows is Array:
		for r: Variant in (raw_rows as Array):
			if r is Dictionary:
				rows.append(r as Dictionary)
	if topic_chart != null:
		topic_chart.set_rows(rows)

	var diag: Dictionary = _last_report.get("diagnostic", {}) as Dictionary
	var lvl: String = str(diag.get("level", "neutral"))
	var lvl_color: Color = COLOR_MID
	if lvl in ["excelente", "bueno"]:
		lvl_color = COLOR_GOOD
	elif lvl in ["critico", "bajo"]:
		lvl_color = COLOR_LOW

	if diag_title != null:
		diag_title.text = str(diag.get("title", "Sin datos"))
	if diag_level != null:
		diag_level.text = "Estado: %s" % lvl.to_upper()
		diag_level.add_theme_color_override("font_color", lvl_color)
	if diag_body != null:
		diag_body.text = str(diag.get("diagnosis", ""))
	if diag_rec != null:
		diag_rec.text = "Recomendacion: " + str(diag.get("recommendation", ""))
	if weak_label != null:
		var weak: Array = diag.get("weak_topics", []) as Array
		if weak.is_empty():
			weak_label.text = "Temas por reforzar: ninguno detectado."
			weak_label.add_theme_color_override("font_color", COLOR_GOOD)
		else:
			var label_map: Dictionary = _build_topic_labels_map()
			var names: Array[String] = []
			for w: Variant in weak:
				var tid: String = str(w)
				names.append(str(label_map.get(tid, tid.capitalize())))
			weak_label.text = "Temas por reforzar: " + ", ".join(names)
			weak_label.add_theme_color_override("font_color", COLOR_LOW)

	_rebuild_table(rows)


func _rebuild_table(rows: Array[Dictionary]) -> void:
	_clear_table()
	if table_list == null:
		return
	if rows.is_empty():
		var empty_lbl: Label = Label.new()
		empty_lbl.text = "No hay intentos para este perfil/filtro. Juega una partida para generar metricas."
		empty_lbl.add_theme_font_size_override("font_size", 15)
		empty_lbl.add_theme_color_override("font_color", Color(0.7, 0.78, 0.74, 1.0))
		table_list.add_child(empty_lbl)
		return

	for r: Dictionary in rows:
		var hbox: HBoxContainer = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 12)
		var cols: Array[String] = [
			str(r.get("label", "")),
			"Aciertos: %d" % int(r.get("correct", 0)),
			"Errores: %d" % int(r.get("mistakes", 0)),
			"%.1f%%" % float(r.get("accuracy_pct", 0.0)),
			"%.2fs" % float(r.get("avg_time_sec", 0.0)),
		]
		for c_idx: int in range(cols.size()):
			var lbl: Label = Label.new()
			lbl.text = cols[c_idx]
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL if c_idx == 0 else Control.SIZE_FILL
			lbl.custom_minimum_size = Vector2(120, 0) if c_idx > 0 else Vector2(220, 0)
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if c_idx == 0 else HORIZONTAL_ALIGNMENT_RIGHT
			lbl.add_theme_font_size_override("font_size", 15)
			hbox.add_child(lbl)
		table_list.add_child(hbox)


func _clear_table() -> void:
	if table_list == null:
		return
	var children: Array[Node] = table_list.get_children()
	for child: Node in children:
		table_list.remove_child(child)
		child.free()


func _on_export_pressed() -> void:
	if _active_profile == null or _last_report.is_empty():
		return
	var saved_path: String = AnalyticsService.save_report_csv(_active_profile, _last_report)
	if status_label != null:
		if not saved_path.is_empty():
			status_label.text = "Reporte exportado localmente en: %s" % saved_path
		else:
			status_label.text = "No se pudo exportar el archivo CSV."


func _on_back_pressed() -> void:
	SceneRouter.change_scene(MAIN_MENU_SCENE, true)
