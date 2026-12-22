class_name PlayerProfile
extends RefCounted

## Estado serializable de un perfil de jugador (schema_version = 1).

const SCHEMA_VERSION: int = 1
const MAX_LOCAL_HISTORY: int = 300

var schema_version: int = SCHEMA_VERSION
var profile_id: String = "default"
var display_name: String = "Jugador"
var role: String = "student"
var active_band_id: String = "band_1"
var active_topic_id: String = "suma"
var practice_mode: String = "solo"
var active_board_id: String = "world_01_dino_valley"
var current_tile: int = 0
var previous_tile: int = 0
var took_shortcut: bool = false
var pending_challenge: bool = false
var in_final_exam: bool = false
var exam_correct: int = 0
var exam_answered: int = 0
var difficulty: int = 0
var coins: int = 0
var tutorial_seen: bool = false
var collectibles_owned: Array[int] = []
var achievements_owned: Array[int] = []
var unlocked_topics: Dictionary = {}
var attempt_history: Array[Dictionary] = []
var saved_at_unix: int = 0


static func create_default(p_id: String = "default", p_name: String = "Jugador") -> PlayerProfile:
	var profile := PlayerProfile.new()
	profile.profile_id = p_id.strip_edges().to_lower()
	if profile.profile_id.is_empty():
		profile.profile_id = "default"
	profile.display_name = p_name.strip_edges()
	if profile.display_name.is_empty():
		profile.display_name = "Jugador"
	return profile


static func from_dict(data: Dictionary) -> PlayerProfile:
	var profile := PlayerProfile.create_default(
		str(data.get("profile_id", "default")),
		str(data.get("display_name", "Jugador"))
	)
	profile.schema_version = int(data.get("schema_version", SCHEMA_VERSION))
	profile.role = str(data.get("role", "student"))
	profile.active_band_id = str(data.get("active_band_id", "band_1"))
	profile.active_topic_id = str(data.get("active_topic_id", "suma"))
	profile.practice_mode = str(data.get("practice_mode", "solo"))
	profile.active_board_id = str(data.get("active_board_id", "world_01_dino_valley"))
	profile.current_tile = maxi(0, int(data.get("current_tile", 0)))
	profile.previous_tile = maxi(0, int(data.get("previous_tile", 0)))
	profile.took_shortcut = bool(data.get("took_shortcut", false))
	profile.pending_challenge = bool(data.get("pending_challenge", false))
	profile.in_final_exam = bool(data.get("in_final_exam", false))
	profile.exam_correct = maxi(0, int(data.get("exam_correct", 0)))
	profile.exam_answered = maxi(0, int(data.get("exam_answered", 0)))
	profile.difficulty = clampi(int(data.get("difficulty", 0)), 0, 2)
	profile.coins = maxi(0, int(data.get("coins", 0)))
	profile.tutorial_seen = bool(data.get("tutorial_seen", false))
	var raw_coll: Variant = data.get("collectibles_owned", [])
	if raw_coll is Array:
		profile.collectibles_owned = JsonStorageService.merge_unique_ints(raw_coll as Array, [])
	var raw_ach: Variant = data.get("achievements_owned", [])
	if raw_ach is Array:
		profile.achievements_owned = JsonStorageService.merge_unique_ints(raw_ach as Array, [])
	var raw_unlocked: Variant = data.get("unlocked_topics", {})
	if raw_unlocked is Dictionary:
		profile.unlocked_topics = (raw_unlocked as Dictionary).duplicate(true)
	var raw_history: Variant = data.get("attempt_history", [])
	if raw_history is Array:
		for item in raw_history:
			if item is Dictionary:
				profile.attempt_history.append((item as Dictionary).duplicate(true))
	profile.saved_at_unix = int(data.get("saved_at_unix", 0))
	return profile


func to_dict() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"profile_id": profile_id,
		"display_name": display_name,
		"role": role,
		"active_band_id": active_band_id,
		"active_topic_id": active_topic_id,
		"practice_mode": practice_mode,
		"active_board_id": active_board_id,
		"current_tile": current_tile,
		"previous_tile": previous_tile,
		"took_shortcut": took_shortcut,
		"pending_challenge": pending_challenge,
		"in_final_exam": in_final_exam,
		"exam_correct": exam_correct,
		"exam_answered": exam_answered,
		"difficulty": difficulty,
		"coins": coins,
		"tutorial_seen": tutorial_seen,
		"collectibles_owned": collectibles_owned.duplicate(),
		"achievements_owned": achievements_owned.duplicate(),
		"unlocked_topics": unlocked_topics.duplicate(true),
		"attempt_history": attempt_history.duplicate(true),
		"saved_at_unix": saved_at_unix,
	}


func get_unlocked_topics_for_band(band_id: String) -> Array[String]:
	var result: Array[String] = []
	var raw: Variant = unlocked_topics.get(band_id, [])
	if raw is Array:
		for item in raw:
			var tid := str(item).strip_edges().to_lower()
			if not tid.is_empty() and not result.has(tid):
				result.append(tid)
	return result


func mark_topic_unlocked(band_id: String, topic_id: String) -> void:
	var tid := topic_id.strip_edges().to_lower()
	if band_id.is_empty() or tid.is_empty():
		return
	var current := get_unlocked_topics_for_band(band_id)
	if not current.has(tid):
		current.append(tid)
		current.sort()
	unlocked_topics[band_id] = current


func append_attempt(record: AttemptRecord) -> void:
	attempt_history.append(record.to_dict())
	if attempt_history.size() > MAX_LOCAL_HISTORY:
		var excess := attempt_history.size() - MAX_LOCAL_HISTORY
		attempt_history = attempt_history.slice(excess)
