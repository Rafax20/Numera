class_name TestContentRepository
extends RefCounted

## Pruebas automatizadas de Fase 2: validez curricular, exactitud aritmetica, aislamiento y determinismo.


static func run_all() -> Dictionary:
	var stats: Dictionary = {"passed": 0, "failed": 0}
	var details: Array[String] = []

	var record: Callable = func(test_name: String, ok: bool, msg: String = "") -> void:
		if ok:
			stats["passed"] = int(stats["passed"]) + 1
			details.append("[PASS] " + test_name)
		else:
			stats["failed"] = int(stats["failed"]) + 1
			details.append("[FAIL] " + test_name + (" - " + msg if not msg.is_empty() else ""))

	var repo_script: GDScript = load("res://core/autoloads/content_repository.gd") as GDScript
	var repo: Node = repo_script.new()
	var catalog_ok: bool = bool(repo.call("load_bands_catalog"))
	var bands: Array = repo.call("get_bands") as Array
	var fp: String = str(repo.call("get_curriculum_fingerprint"))
	record.call("bands.json carga 2 bandas", catalog_ok and bands.size() == 2, "bandas=%d" % bands.size())
	record.call("curriculum_fingerprint SHA-256 corto (16 chars)", fp.length() == 16, "fp=" + fp)

	# Validacion de band_1 (36 preguntas) y band_4 (66 preguntas)
	var b1_raw: Variant = JsonStorageService.load_json_variant("res://data/curriculum/bands/band_1/questions.json")
	var b4_raw: Variant = JsonStorageService.load_json_variant("res://data/curriculum/bands/band_4/questions.json")
	var b1_check: Dictionary = repo_script.call("validate_raw_questions", b1_raw as Array, "band_1") if (b1_raw is Array) else {"valid": false, "errors": ["JSON ausente"]}
	var b4_check: Dictionary = repo_script.call("validate_raw_questions", b4_raw as Array, "band_4") if (b4_raw is Array) else {"valid": false, "errors": ["JSON ausente"]}
	record.call("band_1 esquema valido (36 preguntas)", bool(b1_check.get("valid", false)) and int(b1_check.get("valid_count", 0)) == 36, str(b1_check.get("errors", [])))
	record.call("band_4 esquema valido (66 preguntas)", bool(b4_check.get("valid", false)) and int(b4_check.get("valid_count", 0)) == 66, str(b4_check.get("errors", [])))

	# Exactitud matematica de todas las preguntas aritmeticas y regla de tres
	var b1_math_errors: Array[String] = _verify_math_accuracy(b1_raw as Array) if (b1_raw is Array) else ["ausente"]
	var b4_math_errors: Array[String] = _verify_math_accuracy(b4_raw as Array) if (b4_raw is Array) else ["ausente"]
	record.call("band_1 exactitud aritmetica 100%", b1_math_errors.is_empty(), ", ".join(b1_math_errors))
	record.call("band_4 exactitud aritmetica + regla_de_tres 100%", b4_math_errors.is_empty(), ", ".join(b4_math_errors))

	# Aislamiento estricto por banda
	var load_b1_ok: bool = bool(repo.call("load_band", "band_1"))
	var pool_b1: Array = repo.call("get_active_questions") as Array
	var only_b1: bool = pool_b1.size() == 36 and _all_match_band(pool_b1, "band_1")
	record.call("Aislamiento estricto al cargar band_1", load_b1_ok and only_b1)

	var load_b4_ok: bool = bool(repo.call("load_band", "band_4"))
	var pool_b4: Array = repo.call("get_active_questions") as Array
	var only_b4: bool = pool_b4.size() == 66 and _all_match_band(pool_b4, "band_4")
	record.call("Aislamiento estricto al cargar band_4", load_b4_ok and only_b4)

	# PrerequisiteValidator sobre band_4 real para division
	var band4: BandDefinition = repo.call("get_band", "band_4") as BandDefinition
	var typed_b4: Array[QuestionData] = []
	for item: Variant in pool_b4:
		if item is QuestionData:
			typed_b4.append(item as QuestionData)
	var empty_unlocked: Array[String] = []
	var div_queue: Array[QuestionData] = PrerequisiteValidator.build_diagnostic_queue(band4, "division", empty_unlocked, typed_b4)
	var div_ok: bool = (
		div_queue.size() == 3
		and div_queue[0].topic_id == "suma" and div_queue[0].difficulty == 0 and div_queue[0].level_band == "band_4"
		and div_queue[1].topic_id == "resta" and div_queue[1].difficulty == 0 and div_queue[1].level_band == "band_4"
		and div_queue[2].topic_id == "multiplicacion" and div_queue[2].difficulty == 0 and div_queue[2].level_band == "band_4"
	)
	record.call("PrerequisiteValidator real para division en band_4", div_ok)

	# Determinismo multijugador por semilla (QuestionGenerator y ContentRepository)
	var gen_a: Array[QuestionData] = QuestionGenerator.generate_batch("band_4", "multiplicacion", 1, 5, 424242)
	var gen_b: Array[QuestionData] = QuestionGenerator.generate_batch("band_4", "multiplicacion", 1, 5, 424242)
	var gen_c: Array[QuestionData] = QuestionGenerator.generate_batch("band_4", "multiplicacion", 1, 5, 999999)
	record.call("QuestionGenerator deterministico con misma semilla", _same_sequence(gen_a, gen_b))
	record.call("QuestionGenerator varia con distinta semilla", not _same_sequence(gen_a, gen_c))

	var gen_math_ok: bool = true
	for gq: QuestionData in gen_a:
		if not _verify_single_math(gq.to_dict()).is_empty():
			gen_math_ok = false
			break
	record.call("QuestionGenerator exactitud matematica en lote", gen_math_ok)

	var topics_div: Array[String] = ["division"]
	var r1: Array = repo.call("get_deterministic_round", topics_div, 1, 8, 777111, true) as Array
	var r2: Array = repo.call("get_deterministic_round", topics_div, 1, 8, 777111, true) as Array
	var rt1: Array[QuestionData] = []
	var rt2: Array[QuestionData] = []
	for q1: Variant in r1:
		rt1.append(q1 as QuestionData)
	for q2: Variant in r2:
		rt2.append(q2 as QuestionData)
	record.call("get_deterministic_round completa con fallback y es reproducible", rt1.size() == 8 and _same_sequence(rt1, rt2))

	repo.free()
	return {"passed": int(stats["passed"]), "failed": int(stats["failed"]), "details": details}


static func _all_match_band(items: Array, expected_band: String) -> bool:
	for item: Variant in items:
		if not (item is QuestionData):
			return false
		if (item as QuestionData).level_band != expected_band:
			return false
	return true


static func _same_sequence(a: Array[QuestionData], b: Array[QuestionData]) -> bool:
	if a.size() != b.size():
		return false
	for i: int in range(a.size()):
		if a[i].id != b[i].id or a[i].prompt != b[i].prompt or a[i].get_correct_answer_text() != b[i].get_correct_answer_text():
			return false
	return true


static func _verify_math_accuracy(raw_list: Array) -> Array[String]:
	var errors: Array[String] = []
	for entry: Variant in raw_list:
		if entry is Dictionary:
			var err: String = _verify_single_math(entry as Dictionary)
			if not err.is_empty():
				errors.append(err)
	return errors


static func _verify_single_math(d: Dictionary) -> String:
	var qid: String = str(d.get("id", "?"))
	var topic: String = str(d.get("topic_id", ""))
	var prompt: String = str(d.get("prompt", "")).strip_edges()
	var expected_ans: int = int(str(d.get("correct_answer", "0")))

	if topic == "regla_de_tres":
		var meta: Variant = d.get("metadata", {})
		if not (meta is Dictionary):
			return "%s: metadata ausente" % qid
		var md: Dictionary = meta as Dictionary
		var a1: int = int(md.get("a1", 0))
		var b1: int = int(md.get("b1", 0))
		var a2: int = int(md.get("a2", 0))
		if a1 == 0 or (b1 * a2) % a1 != 0:
			return "%s: regla de tres no exacta" % qid
		var calc_r3: int = (b1 * a2) / a1
		return "" if calc_r3 == expected_ans else "%s: esperaba %d, tiene %d" % [qid, calc_r3, expected_ans]

	var parts: PackedStringArray = prompt.split(" ")
	if parts.size() != 3:
		return "%s: formato aritmetico inesperado '%s'" % [qid, prompt]
	var x: int = int(parts[0])
	var op: String = parts[1]
	var y: int = int(parts[2])
	var calc: int = 0
	match op:
		"+":
			calc = x + y
		"-":
			calc = x - y
		"x":
			calc = x * y
		"/":
			if y == 0 or x % y != 0:
				return "%s: division no exacta" % qid
			calc = x / y
		_:
			return "%s: operador desconocido '%s'" % [qid, op]
	return "" if calc == expected_ans else "%s: %s dio %d != %d" % [qid, prompt, calc, expected_ans]
