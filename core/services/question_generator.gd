class_name QuestionGenerator
extends RefCounted

## Generador deterministico de retos matematicos por semilla y huella SHA-256 de curriculum.


static func generate_batch(
	band_id: String,
	topic_id: String,
	difficulty: int,
	count: int,
	seed_value: int
) -> Array[QuestionData]:
	var out: Array[QuestionData] = []
	if count <= 0:
		return out

	var clean_band: String = band_id.strip_edges().to_lower()
	var clean_topic: String = topic_id.strip_edges().to_lower()
	var clamped_diff: int = clampi(difficulty, 0, 2)

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	for i: int in range(count):
		var q: QuestionData = _generate_single(rng, clean_band, clean_topic, clamped_diff, seed_value, i)
		if q != null and q.is_valid():
			out.append(q)
	return out


static func shuffle_deterministic(items: Array[QuestionData], seed_value: int) -> Array[QuestionData]:
	var copy: Array[QuestionData] = items.duplicate()
	if copy.size() <= 1:
		return copy
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i: int in range(copy.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: QuestionData = copy[i]
		copy[i] = copy[j]
		copy[j] = tmp
	return copy


static func compute_curriculum_fingerprint(bands_json_path: String = "res://data/curriculum/bands.json") -> String:
	if not FileAccess.file_exists(bands_json_path):
		return ""
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)

	var bands_text: String = FileAccess.get_file_as_string(bands_json_path)
	ctx.update(bands_text.to_utf8_buffer())

	var raw_data: Variant = JsonStorageService.load_json_variant(bands_json_path)
	if raw_data is Dictionary:
		var raw_bands: Variant = (raw_data as Dictionary).get("bands", [])
		if raw_bands is Array:
			for entry: Variant in (raw_bands as Array):
				if not (entry is Dictionary):
					continue
				var qfile: String = str((entry as Dictionary).get("question_file", "")).strip_edges()
				if not qfile.is_empty() and FileAccess.file_exists(qfile):
					ctx.update(qfile.to_utf8_buffer())
					ctx.update(FileAccess.get_file_as_string(qfile).to_utf8_buffer())

	var digest: String = ctx.finish().hex_encode()
	return digest.substr(0, 16)


static func _generate_single(
	rng: RandomNumberGenerator,
	band_id: String,
	topic_id: String,
	difficulty: int,
	seed_value: int,
	index: int
) -> QuestionData:
	var a: int = 0
	var b: int = 0
	var answer: int = 0
	var prompt: String = ""
	var hint: String = ""
	var explanation: String = ""

	match topic_id:
		"resta":
			var sub_range: Vector2i = _get_add_sub_range(band_id, difficulty)
			a = rng.randi_range(sub_range.x + 1, sub_range.y)
			b = rng.randi_range(1, maxi(1, a - 1))
			answer = a - b
			prompt = "%d - %d" % [a, b]
			hint = "Calcula cuanto le falta a %d para llegar a %d." % [b, a]
			explanation = "%d - %d = %d." % [a, b, answer]
		"multiplicacion":
			var mul_a: Vector2i = _get_mul_range(difficulty, true)
			var mul_b: Vector2i = _get_mul_range(difficulty, false)
			a = rng.randi_range(mul_a.x, mul_a.y)
			b = rng.randi_range(mul_b.x, mul_b.y)
			answer = a * b
			prompt = "%d x %d" % [a, b]
			hint = "Descompon el primer numero y suma los productos."
			explanation = "%d x %d = %d." % [a, b, answer]
		"division":
			var div_divisor: Vector2i = _get_div_range(difficulty, true)
			var div_quot: Vector2i = _get_div_range(difficulty, false)
			b = rng.randi_range(div_divisor.x, div_divisor.y)
			answer = rng.randi_range(div_quot.x, div_quot.y)
			a = b * answer
			prompt = "%d / %d" % [a, b]
			hint = "Busca que numero multiplicado por %d da %d." % [b, a]
			explanation = "%d / %d = %d." % [a, b, answer]
		_:
			topic_id = "suma"
			var add_range: Vector2i = _get_add_sub_range(band_id, difficulty)
			a = rng.randi_range(add_range.x, maxi(add_range.x, add_range.y - 2))
			b = rng.randi_range(1, maxi(2, add_range.y / 2))
			answer = a + b
			prompt = "%d + %d" % [a, b]
			hint = "Agrupa primero en decenas y suma el resto."
			explanation = "%d + %d = %d." % [a, b, answer]

	var distractors: Array = _build_distractors(rng, answer, topic_id)
	var data: Dictionary = {
		"id": "gen_%s_%s_d%d_s%d_%d" % [band_id, topic_id, difficulty, abs(seed_value), index],
		"subject": "matematicas",
		"level_band": band_id,
		"topic_id": topic_id,
		"difficulty": difficulty,
		"question_type": "multiple_choice",
		"prompt": prompt,
		"correct_answer": str(answer),
		"distractors": distractors,
		"hint": hint,
		"explanation": explanation,
		"media_ref": "",
		"metadata": {
			"generated": true,
			"seed": seed_value,
		},
	}
	return QuestionData.from_dict(data)


static func _get_add_sub_range(band_id: String, difficulty: int) -> Vector2i:
	if band_id == "band_1":
		match difficulty:
			0:
				return Vector2i(1, 9)
			1:
				return Vector2i(5, 19)
			_:
				return Vector2i(10, 39)
	match difficulty:
		0:
			return Vector2i(10, 49)
		1:
			return Vector2i(30, 120)
		_:
			return Vector2i(100, 450)


static func _get_mul_range(difficulty: int, is_first: bool) -> Vector2i:
	match difficulty:
		0:
			return Vector2i(2, 6) if is_first else Vector2i(2, 9)
		1:
			return Vector2i(4, 12) if is_first else Vector2i(4, 9)
		_:
			return Vector2i(11, 24) if is_first else Vector2i(5, 9)


static func _get_div_range(difficulty: int, is_divisor: bool) -> Vector2i:
	match difficulty:
		0:
			return Vector2i(2, 6) if is_divisor else Vector2i(2, 9)
		1:
			return Vector2i(3, 9) if is_divisor else Vector2i(5, 15)
		_:
			return Vector2i(4, 9) if is_divisor else Vector2i(12, 29)


static func _build_distractors(rng: RandomNumberGenerator, correct_value: int, topic_id: String) -> Array:
	var candidates: Array[int] = []
	var offsets: Array[int] = []
	if topic_id in ["suma", "resta"]:
		offsets.assign([-10, -3, -2, -1, 1, 2, 3, 5, 10])
	else:
		offsets.assign([-6, -4, -2, -1, 1, 2, 4, 6, 10])
	for off: int in offsets:
		var cand: int = correct_value + off
		if cand >= 0 and cand != correct_value and not candidates.has(cand):
			candidates.append(cand)
	for i: int in range(candidates.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: int = candidates[i]
		candidates[i] = candidates[j]
		candidates[j] = tmp
	var picked: Array = []
	for k: int in range(candidates.size()):
		if picked.size() >= 3:
			break
		picked.append(str(candidates[k]))
	var fallback_val: int = correct_value + 1
	while picked.size() < 3:
		var fs: String = str(fallback_val)
		if fallback_val != correct_value and not picked.has(fs):
			picked.append(fs)
		fallback_val += 1
	return picked
