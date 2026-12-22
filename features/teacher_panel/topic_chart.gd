class_name TopicChart
extends Control

## Grafico 2D de barras por tema (dinamico sobre per_topic_rows, sin librerias externas).

const COLOR_GOOD: Color = Color(0.32, 0.85, 0.6, 1.0)
const COLOR_MID: Color = Color(0.96, 0.77, 0.33, 1.0)
const COLOR_LOW: Color = Color(0.96, 0.46, 0.42, 1.0)
const COLOR_TRACK: Color = Color(0.08, 0.16, 0.14, 1.0)
const COLOR_TEXT: Color = Color(0.95, 0.93, 0.87, 1.0)
const COLOR_MUTED: Color = Color(0.68, 0.78, 0.74, 1.0)

var _rows: Array[Dictionary] = []


func set_rows(rows: Array[Dictionary]) -> void:
	_rows = rows.duplicate(true)
	queue_redraw()


func _draw() -> void:
	var font: Font = get_theme_default_font()
	var sz: Vector2 = size
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.06, 0.13, 0.11, 0.72), true)
	if font == null:
		return

	if _rows.is_empty():
		var msg: String = "Sin intentos registrados aun para graficar."
		draw_string(font, Vector2(20.0, sz.y * 0.5), msg, HORIZONTAL_ALIGNMENT_CENTER, maxf(100.0, sz.x - 40.0), 16, COLOR_MUTED)
		return

	var count: int = _rows.size()
	var top_pad: float = 20.0
	var bottom_pad: float = 18.0
	var left_label_w: float = 165.0
	var right_info_w: float = 128.0
	var bar_area_w: float = maxf(80.0, sz.x - left_label_w - right_info_w - 28.0)
	var avail_h: float = maxf(60.0, sz.y - top_pad - bottom_pad)
	var row_h: float = minf(48.0, avail_h / float(count))
	var bar_h: float = clampf(row_h * 0.54, 14.0, 26.0)

	for i: int in range(count):
		var r: Dictionary = _rows[i]
		var label_text: String = str(r.get("label", r.get("topic_id", "")))
		var pct: float = clampf(float(r.get("accuracy_pct", 0.0)), 0.0, 100.0)
		var avg_t: float = float(r.get("avg_time_sec", 0.0))
		var cy: float = top_pad + float(i) * row_h + row_h * 0.5

		var short_label: String = label_text if label_text.length() <= 18 else label_text.substr(0, 16) + ".."
		draw_string(font, Vector2(14.0, cy + 5.0), short_label, HORIZONTAL_ALIGNMENT_LEFT, left_label_w - 10.0, 15, COLOR_TEXT)

		var track_rect: Rect2 = Rect2(left_label_w, cy - bar_h * 0.5, bar_area_w, bar_h)
		draw_rect(track_rect, COLOR_TRACK, true)

		var fill_color: Color = COLOR_GOOD if pct >= 75.0 else (COLOR_MID if pct >= 50.0 else COLOR_LOW)
		var fill_w: float = bar_area_w * (pct / 100.0)
		if fill_w > 0.5:
			draw_rect(Rect2(track_rect.position, Vector2(fill_w, bar_h)), fill_color, true)

		var stats_text: String = "%.0f%%  (%.1fs)" % [pct, avg_t]
		draw_string(font, Vector2(left_label_w + bar_area_w + 12.0, cy + 5.0), stats_text, HORIZONTAL_ALIGNMENT_LEFT, right_info_w, 14, COLOR_MUTED)
