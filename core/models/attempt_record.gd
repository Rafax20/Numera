class_name AttemptRecord
extends RefCounted

## Registro individual de intento pedagogico para motor adaptativo y diagnostico.

var topic_id: String = ""
var question_id: String = ""
var level_band: String = "band_1"
var difficulty: int = 0
var is_correct: bool = false
var response_time_sec: float = 0.0
var minigame_id: String = ""
var timestamp_unix: int = 0


static func create(
	p_topic_id: String,
	p_question_id: String,
	p_level_band: String,
	p_difficulty: int,
	p_is_correct: bool,
	p_response_time_sec: float,
	p_minigame_id: String = ""
) -> AttemptRecord:
	var rec := AttemptRecord.new()
	rec.topic_id = p_topic_id.strip_edges().to_lower()
	rec.question_id = p_question_id.strip_edges()
	rec.level_band = p_level_band.strip_edges()
	rec.difficulty = clampi(p_difficulty, 0, 2)
	rec.is_correct = p_is_correct
	rec.response_time_sec = maxf(0.1, p_response_time_sec)
	rec.minigame_id = p_minigame_id.strip_edges()
	rec.timestamp_unix = int(Time.get_unix_time_from_system())
	return rec


static func from_dict(data: Dictionary) -> AttemptRecord:
	var rec := AttemptRecord.new()
	rec.topic_id = str(data.get("topic_id", "")).strip_edges().to_lower()
	rec.question_id = str(data.get("question_id", "")).strip_edges()
	rec.level_band = str(data.get("level_band", "band_1")).strip_edges()
	rec.difficulty = clampi(int(data.get("difficulty", 0)), 0, 2)
	rec.is_correct = bool(data.get("is_correct", false))
	rec.response_time_sec = maxf(0.1, float(data.get("response_time_sec", 0.1)))
	rec.minigame_id = str(data.get("minigame_id", "")).strip_edges()
	rec.timestamp_unix = int(data.get("timestamp_unix", 0))
	return rec


func to_dict() -> Dictionary:
	return {
		"topic_id": topic_id,
		"question_id": question_id,
		"level_band": level_band,
		"difficulty": difficulty,
		"is_correct": is_correct,
		"response_time_sec": snappedf(response_time_sec, 0.001),
		"minigame_id": minigame_id,
		"timestamp_unix": timestamp_unix,
	}
