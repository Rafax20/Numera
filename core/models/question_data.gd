class_name QuestionData
extends Resource

## Esquema unico y agnostico de pregunta para Numera.

const VALID_TYPES: Array[String] = [
	"multiple_choice",
	"match_pairs",
	"classify",
	"sequence",
	"true_false",
	"step_by_step",
]

@export var id: String = ""
@export var subject: String = "matematicas"
@export var level_band: String = "band_1"
@export var topic_id: String = ""
@export var difficulty: int = 0
@export var question_type: String = "multiple_choice"
@export var prompt: String = ""
@export var hint: String = ""
@export var explanation: String = ""
@export var media_ref: String = ""

var correct_answer: Variant = ""
var distractors: Array = []
var metadata: Dictionary = {}


static func from_dict(data: Dictionary) -> QuestionData:
	var q := QuestionData.new()
	q.id = str(data.get("id", "")).strip_edges()
	q.subject = str(data.get("subject", "matematicas")).strip_edges()
	q.level_band = str(data.get("level_band", "band_1")).strip_edges()
	q.topic_id = str(data.get("topic_id", "")).strip_edges().to_lower()
	q.difficulty = int(data.get("difficulty", 0))
	q.question_type = str(data.get("question_type", "multiple_choice")).strip_edges()
	q.prompt = str(data.get("prompt", "")).strip_edges()
	q.hint = str(data.get("hint", "")).strip_edges()
	q.explanation = str(data.get("explanation", "")).strip_edges()
	q.media_ref = str(data.get("media_ref", "")).strip_edges()
	q.correct_answer = data.get("correct_answer", "")
	var raw_distractors: Variant = data.get("distractors", [])
	if raw_distractors is Array:
		q.distractors = (raw_distractors as Array).duplicate(true)
	var raw_meta: Variant = data.get("metadata", {})
	if raw_meta is Dictionary:
		q.metadata = (raw_meta as Dictionary).duplicate(true)
	return q


func to_dict() -> Dictionary:
	return {
		"id": id,
		"subject": subject,
		"level_band": level_band,
		"topic_id": topic_id,
		"difficulty": difficulty,
		"question_type": question_type,
		"prompt": prompt,
		"correct_answer": correct_answer,
		"distractors": distractors.duplicate(true),
		"hint": hint,
		"explanation": explanation,
		"media_ref": media_ref,
		"metadata": metadata.duplicate(true),
	}


func get_correct_answer_text() -> String:
	if correct_answer == null:
		return ""
	return str(correct_answer).strip_edges()


func is_valid() -> bool:
	if id.is_empty() or level_band.is_empty() or topic_id.is_empty() or prompt.is_empty():
		return false
	if difficulty < 0 or difficulty > 2:
		return false
	if not VALID_TYPES.has(question_type):
		return false
	var correct_text := get_correct_answer_text()
	if correct_text.is_empty():
		return false
	if question_type == "multiple_choice":
		if distractors.size() < 2:
			return false
		var seen: Array[String] = [correct_text]
		for d in distractors:
			var dt := str(d).strip_edges()
			if dt.is_empty() or seen.has(dt):
				return false
			seen.append(dt)
	return true


func get_shuffled_options() -> Array[String]:
	var options: Array[String] = [get_correct_answer_text()]
	for d in distractors:
		var dt := str(d).strip_edges()
		if not dt.is_empty() and not options.has(dt):
			options.append(dt)
	options.shuffle()
	return options
