class_name BandDefinition
extends RefCounted

## Definicion data-driven de una banda curricular aislada (level_band).

var band_id: String = ""
var display_name: String = ""
var grade_equiv: int = 0
var question_file: String = ""
var prerequisite_band: String = ""
var fast_threshold_sec: float = 5.0
var slow_threshold_sec: float = 11.0
var max_consecutive_errors: int = 2
var topics: Array[Dictionary] = []


static func from_dict(data: Dictionary) -> BandDefinition:
	var band := BandDefinition.new()
	band.band_id = str(data.get("band_id", "")).strip_edges()
	band.display_name = str(data.get("display_name", band.band_id)).strip_edges()
	band.grade_equiv = int(data.get("grade_equiv", 0))
	band.question_file = str(data.get("question_file", "")).strip_edges()
	band.prerequisite_band = str(data.get("prerequisite_band", "")).strip_edges()
	var raw_thresholds: Variant = data.get("adaptive_thresholds", {})
	if raw_thresholds is Dictionary:
		var th := raw_thresholds as Dictionary
		band.fast_threshold_sec = float(th.get("fast_threshold_sec", 5.0))
		band.slow_threshold_sec = float(th.get("slow_threshold_sec", 11.0))
		band.max_consecutive_errors = maxi(1, int(th.get("max_consecutive_errors", 2)))
	var raw_topics: Variant = data.get("topics", [])
	if raw_topics is Array:
		for item in raw_topics:
			if item is Dictionary:
				band.topics.append((item as Dictionary).duplicate(true))
	return band


func has_topic(topic_id: String) -> bool:
	var normalized := topic_id.strip_edges().to_lower()
	for t in topics:
		if str(t.get("topic_id", "")).strip_edges().to_lower() == normalized:
			return true
	return false


func get_topic_label(topic_id: String) -> String:
	var normalized := topic_id.strip_edges().to_lower()
	for t in topics:
		if str(t.get("topic_id", "")).strip_edges().to_lower() == normalized:
			return str(t.get("label", normalized.capitalize()))
	return normalized.capitalize()


func get_topic_labels_map() -> Dictionary:
	var labels: Dictionary = {}
	for t in topics:
		var tid := str(t.get("topic_id", "")).strip_edges().to_lower()
		if not tid.is_empty():
			labels[tid] = str(t.get("label", tid.capitalize()))
	return labels


func get_topic_prerequisites(topic_id: String) -> Array[String]:
	var normalized := topic_id.strip_edges().to_lower()
	var result: Array[String] = []
	for t in topics:
		if str(t.get("topic_id", "")).strip_edges().to_lower() == normalized:
			var raw_prereqs: Variant = t.get("prerequisites", [])
			if raw_prereqs is Array:
				for p in raw_prereqs:
					var pid := str(p).strip_edges().to_lower()
					if not pid.is_empty() and not result.has(pid):
						result.append(pid)
			break
	return result


func get_cumulative_topics(topic_id: String) -> Array[String]:
	var normalized := topic_id.strip_edges().to_lower()
	var result: Array[String] = get_topic_prerequisites(normalized)
	if not normalized.is_empty() and not result.has(normalized):
		result.append(normalized)
	return result
