class_name AnalyticsService
extends RefCounted

## Servicio puro de analitica y exportacion CSV para el Panel Docente y de Progreso.


static func build_profile_report(
	profile: PlayerProfile,
	topic_labels: Dictionary = {},
	band_filter: String = ""
) -> Dictionary:
	var clean_filter: String = band_filter.strip_edges()
	var records: Array[AttemptRecord] = []
	if profile != null:
		for raw_entry: Dictionary in profile.attempt_history:
			var rec: AttemptRecord = AttemptRecord.from_dict(raw_entry)
			if not clean_filter.is_empty() and rec.level_band != clean_filter:
				continue
			records.append(rec)

	var diag: Dictionary = DiagnosticEngine.analyze(records, topic_labels)
	var per_topic_raw: Dictionary = diag.get("per_topic", {}) as Dictionary
	var keys: Array[String] = []
	for k: Variant in per_topic_raw.keys():
		keys.append(str(k))
	keys.sort()

	var per_topic_rows: Array[Dictionary] = []
	for tid: String in keys:
		var bucket: Dictionary = per_topic_raw[tid] as Dictionary
		var correct: int = int(bucket.get("correct", 0))
		var mistakes: int = int(bucket.get("mistakes", 0))
		var total: int = correct + mistakes
		per_topic_rows.append({
			"topic_id": tid,
			"label": str(bucket.get("label", tid.capitalize())),
			"correct": correct,
			"mistakes": mistakes,
			"total": total,
			"accuracy_pct": float(bucket.get("accuracy_pct", 0.0)),
			"avg_time_sec": float(bucket.get("avg_time_sec", 0.0)),
		})

	return {
		"profile_id": profile.profile_id if profile != null else "default",
		"display_name": profile.display_name if profile != null else "Jugador",
		"band_filter": clean_filter,
		"total_attempts": records.size(),
		"accuracy_pct": float(diag.get("accuracy_pct", 0.0)),
		"avg_time_sec": float(diag.get("avg_time_sec", 0.0)),
		"coins": profile.coins if profile != null else 0,
		"collectibles_count": profile.collectibles_owned.size() if profile != null else 0,
		"achievements_count": profile.achievements_owned.size() if profile != null else 0,
		"current_tile": profile.current_tile if profile != null else 0,
		"difficulty_label": BoardLogicService.get_difficulty_label(profile.difficulty if profile != null else 0),
		"diagnostic": diag,
		"per_topic_rows": per_topic_rows,
	}


static func export_report_csv(profile: PlayerProfile, report: Dictionary) -> String:
	var lines: Array[String] = []
	lines.append("perfil,banda_filtro,intentos,precision_pct,tiempo_prom_sec,monedas,laminas,logros,nivel_diagnostico")
	var diag: Dictionary = report.get("diagnostic", {}) as Dictionary
	var safe_name: String = _csv_escape(profile.display_name if profile != null else str(report.get("display_name", "Jugador")))
	var safe_band: String = _csv_escape(str(report.get("band_filter", "todas")))
	if safe_band.is_empty():
		safe_band = "todas"
	lines.append("%s,%s,%d,%.1f,%.2f,%d,%d,%d,%s" % [
		safe_name,
		safe_band,
		int(report.get("total_attempts", 0)),
		float(report.get("accuracy_pct", 0.0)),
		float(report.get("avg_time_sec", 0.0)),
		int(report.get("coins", 0)),
		int(report.get("collectibles_count", 0)),
		int(report.get("achievements_count", 0)),
		_csv_escape(str(diag.get("level", "neutral"))),
	])
	lines.append("")
	lines.append("topic_id,tema,aciertos,errores,total,precision_pct,tiempo_prom_sec")
	var rows: Variant = report.get("per_topic_rows", [])
	if rows is Array:
		for raw_row: Variant in (rows as Array):
			if not (raw_row is Dictionary):
				continue
			var r: Dictionary = raw_row as Dictionary
			lines.append("%s,%s,%d,%d,%d,%.1f,%.2f" % [
				_csv_escape(str(r.get("topic_id", ""))),
				_csv_escape(str(r.get("label", ""))),
				int(r.get("correct", 0)),
				int(r.get("mistakes", 0)),
				int(r.get("total", 0)),
				float(r.get("accuracy_pct", 0.0)),
				float(r.get("avg_time_sec", 0.0)),
			])
	return "\n".join(lines) + "\n"


static func save_report_csv(
	profile: PlayerProfile,
	report: Dictionary,
	dir_path: String = "user://reports"
) -> String:
	var abs_dir: String = ProjectSettings.globalize_path(dir_path)
	var mk_err: Error = DirAccess.make_dir_recursive_absolute(abs_dir)
	if mk_err != OK and not DirAccess.dir_exists_absolute(abs_dir):
		return ""
	var pid: String = profile.profile_id if profile != null else "default"
	var regex: RegEx = RegEx.new()
	regex.compile("[^a-z0-9_-]")
	var safe_pid: String = regex.sub(pid.strip_edges().to_lower(), "_", true)
	if safe_pid.is_empty():
		safe_pid = "default"
	var stamp: int = int(Time.get_unix_time_from_system())
	var file_path: String = dir_path.path_join("reporte_%s_%d.csv" % [safe_pid, stamp])
	var f: FileAccess = FileAccess.open(file_path, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(export_report_csv(profile, report))
	f.close()
	return file_path


static func _csv_escape(raw: String) -> String:
	var clean: String = raw.replace("\"", "'").replace("\n", " ").replace("\r", " ")
	if clean.contains(","):
		return "\"%s\"" % clean
	return clean
