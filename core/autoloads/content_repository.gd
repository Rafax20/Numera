extends Node

## Autoload 3/7: Fuente unica de bandas y preguntas aisladas (QuestionData).

signal bands_loaded(band_ids: Array[String])
signal band_activated(band_id: String, question_count: int)

const BANDS_CATALOG_PATH: String = "res://data/curriculum/bands.json"

var _bands_by_id: Dictionary = {}
var _band_order: Array[String] = []
var _active_band_id: String = ""
var _active_questions: Array[QuestionData] = []
var _curriculum_fingerprint: String = ""


func _ready() -> void:
	load_bands_catalog()


func load_bands_catalog(path: String = BANDS_CATALOG_PATH) -> bool:
	_bands_by_id.clear()
	_band_order.clear()
	if not FileAccess.file_exists(path):
		return false

	var raw_data: Variant = JsonStorageService.load_json_variant(path)
	if not (raw_data is Dictionary):
		push_warning("ContentRepository: Formato invalido en %s" % path)
		return false

	var raw_bands: Variant = (raw_data as Dictionary).get("bands", [])
	if not (raw_bands is Array):
		return false

	for entry in raw_bands:
		if not (entry is Dictionary):
			continue
		var band := BandDefinition.from_dict(entry as Dictionary)
		if band.band_id.is_empty():
			continue
		_bands_by_id[band.band_id] = band
		_band_order.append(band.band_id)

	_curriculum_fingerprint = QuestionGenerator.compute_curriculum_fingerprint(path)
	bands_loaded.emit(_band_order.duplicate())
	return not _band_order.is_empty()


func get_curriculum_fingerprint() -> String:
	return _curriculum_fingerprint


func get_bands() -> Array[BandDefinition]:
	var result: Array[BandDefinition] = []
	for bid in _band_order:
		result.append(_bands_by_id[bid] as BandDefinition)
	return result


func get_band(band_id: String) -> BandDefinition:
	if _bands_by_id.has(band_id):
		return _bands_by_id[band_id] as BandDefinition
	return null


func get_active_band_id() -> String:
	return _active_band_id


func get_active_questions() -> Array[QuestionData]:
	return _active_questions.duplicate()


func load_band(band_id: String) -> bool:
	var band := get_band(band_id)
	if band == null:
		push_warning("ContentRepository: Banda no encontrada: %s" % band_id)
		return false

	var raw_list: Variant = JsonStorageService.load_json_variant(band.question_file)
	if not (raw_list is Array):
		push_warning("ContentRepository: Banco de banda invalido o ausente: %s" % band.question_file)
		return false

	_active_questions.clear()
	var seen_ids: Dictionary = {}
	for entry in raw_list:
		if not (entry is Dictionary):
			continue
		var q := QuestionData.from_dict(entry as Dictionary)
		if q.level_band != band_id or seen_ids.has(q.id) or not q.is_valid():
			continue
		seen_ids[q.id] = true
		_active_questions.append(q)

	_active_band_id = band_id
	band_activated.emit(_active_band_id, _active_questions.size())
	return not _active_questions.is_empty()


func get_questions(
	topic_ids: Array[String] = [],
	difficulty: int = -1,
	question_type: String = ""
) -> Array[QuestionData]:
	var normalized_topics: Array[String] = []
	for tid in topic_ids:
		normalized_topics.append(tid.strip_edges().to_lower())

	var result: Array[QuestionData] = []
	for q in _active_questions:
		if not normalized_topics.is_empty() and not normalized_topics.has(q.topic_id):
			continue
		if difficulty >= 0 and q.difficulty != difficulty:
			continue
		if not question_type.is_empty() and q.question_type != question_type:
			continue
		result.append(q)
	return result


func get_deterministic_round(
	topic_ids: Array[String],
	difficulty: int,
	count: int,
	seed_value: int,
	allow_generated_fallback: bool = true
) -> Array[QuestionData]:
	var pool: Array[QuestionData] = get_questions(topic_ids, difficulty)
	var shuffled: Array[QuestionData] = QuestionGenerator.shuffle_deterministic(pool, seed_value)
	var round_list: Array[QuestionData] = []
	var take_count: int = mini(count, shuffled.size())
	for i: int in range(take_count):
		round_list.append(shuffled[i])

	if round_list.size() < count and allow_generated_fallback:
		var missing: int = count - round_list.size()
		var gen_topic: String = topic_ids[0] if not topic_ids.is_empty() else "suma"
		var gen_band: String = _active_band_id if not _active_band_id.is_empty() else "band_1"
		var generated: Array[QuestionData] = QuestionGenerator.generate_batch(
			gen_band,
			gen_topic,
			maxi(0, difficulty),
			missing,
			seed_value + 7919
		)
		for gq: QuestionData in generated:
			round_list.append(gq)
	return round_list


static func validate_raw_questions(raw_list: Array, expected_band: String = "") -> Dictionary:
	var valid_count := 0
	var errors: Array[String] = []
	var seen_ids: Dictionary = {}

	for i in range(raw_list.size()):
		var entry: Variant = raw_list[i]
		if not (entry is Dictionary):
			errors.append("Indice %d: entrada no es un diccionario." % i)
			continue
		var q := QuestionData.from_dict(entry as Dictionary)
		if seen_ids.has(q.id):
			errors.append("Indice %d: ID duplicado '%s'." % [i, q.id])
			continue
		if not expected_band.is_empty() and q.level_band != expected_band:
			errors.append("Pregunta '%s': level_band '%s' != '%s'." % [q.id, q.level_band, expected_band])
			continue
		if not q.is_valid():
			errors.append("Pregunta '%s': campos invalidos o distractores duplicados." % q.id)
			continue
		seen_ids[q.id] = true
		valid_count += 1

	return {
		"valid": errors.is_empty(),
		"valid_count": valid_count,
		"total_count": raw_list.size(),
		"errors": errors,
	}
