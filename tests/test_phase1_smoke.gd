class_name TestPhase1Smoke
extends RefCounted

## Pruebas smoke offline de Fase 1 (modelos, prerrequisitos, motor adaptativo, diagnostico y guardado).


static func run_all(audio_mgr: Node = null, persistence_svc: Node = null) -> Dictionary:
	var stats: Dictionary = {"passed": 0, "failed": 0}
	var details: Array[String] = []

	var record: Callable = func(test_name: String, ok: bool, msg: String = "") -> void:
		if ok:
			stats["passed"] = int(stats["passed"]) + 1
			details.append("[PASS] " + test_name)
		else:
			stats["failed"] = int(stats["failed"]) + 1
			details.append("[FAIL] " + test_name + (" - " + msg if not msg.is_empty() else ""))

	# 1. QuestionData validacion y mezcla
	var q_valid := QuestionData.from_dict({
		"id": "math_b4_mul_t1",
		"subject": "matematicas",
		"level_band": "band_4",
		"topic_id": "multiplicacion",
		"difficulty": 1,
		"question_type": "multiple_choice",
		"prompt": "12 x 4",
		"correct_answer": "48",
		"distractors": ["36", "44", "52"],
		"hint": "Suma 12 cuatro veces.",
		"explanation": "12 x 4 = 48.",
	})
	record.call("QuestionData valido", q_valid.is_valid())
	record.call("QuestionData 4 opciones unicas", q_valid.get_shuffled_options().size() == 4)

	var q_invalid := QuestionData.from_dict({
		"id": "bad_1",
		"level_band": "band_4",
		"topic_id": "suma",
		"difficulty": 0,
		"prompt": "2 + 2",
		"correct_answer": "4",
		"distractors": ["4", "5", "6"],
	})
	record.call("QuestionData detecta distractor duplicado", not q_invalid.is_valid())

	# 2. BandDefinition y PrerequisiteValidator (aislamiento de banda + difficulty 0)
	var band4 := BandDefinition.from_dict({
		"band_id": "band_4",
		"display_name": "Nivel 4",
		"grade_equiv": 4,
		"adaptive_thresholds": {"fast_threshold_sec": 5.0, "slow_threshold_sec": 11.0, "max_consecutive_errors": 2},
		"topics": [
			{"topic_id": "suma", "label": "Suma", "prerequisites": []},
			{"topic_id": "resta", "label": "Resta", "prerequisites": ["suma"]},
			{"topic_id": "multiplicacion", "label": "Multiplicacion", "prerequisites": ["suma", "resta"]},
		],
	})
	var q_sum_b4_e := QuestionData.from_dict({
		"id": "b4_s0", "level_band": "band_4", "topic_id": "suma", "difficulty": 0,
		"prompt": "15 + 10", "correct_answer": "25", "distractors": ["20", "30", "24"],
	})
	var q_sum_b4_h := QuestionData.from_dict({
		"id": "b4_s2", "level_band": "band_4", "topic_id": "suma", "difficulty": 2,
		"prompt": "180 + 95", "correct_answer": "275", "distractors": ["265", "285", "270"],
	})
	var q_sub_b4_e := QuestionData.from_dict({
		"id": "b4_r0", "level_band": "band_4", "topic_id": "resta", "difficulty": 0,
		"prompt": "20 - 8", "correct_answer": "12", "distractors": ["11", "13", "10"],
	})
	var q_sum_b1_e := QuestionData.from_dict({
		"id": "b1_s0", "level_band": "band_1", "topic_id": "suma", "difficulty": 0,
		"prompt": "2 + 1", "correct_answer": "3", "distractors": ["2", "4", "5"],
	})
	var pool: Array[QuestionData] = [q_sum_b4_e, q_sum_b4_h, q_sub_b4_e, q_sum_b1_e]
	var unlocked: Array[String] = []
	var diag_q := PrerequisiteValidator.build_diagnostic_queue(band4, "multiplicacion", unlocked, pool)
	var isolation_ok := (
		diag_q.size() == 2
		and diag_q[0].id == "b4_s0"
		and diag_q[1].id == "b4_r0"
	)
	record.call("PrerequisiteValidator aisla banda y elige dificultad 0", isolation_ok)

	# 3. AdaptiveEngine
	var engine_script := load("res://core/autoloads/adaptive_engine.gd") as GDScript
	var engine: Node = engine_script.new()
	engine.call("configure_for_band", band4)
	var up_diff := int(engine.call("evaluate_performance", 0, true, 3.0))
	var hold_diff := int(engine.call("evaluate_performance", 1, true, 8.0))
	var slow_diff := int(engine.call("evaluate_performance", 2, true, 14.0))
	engine.call("reset_session_metrics")
	var err1 := int(engine.call("evaluate_performance", 1, false, 4.0))
	var err2 := int(engine.call("evaluate_performance", 1, false, 4.0))
	engine.free()
	record.call("AdaptiveEngine acelera en acierto rapido", up_diff == 1)
	record.call("AdaptiveEngine consolida en ritmo medio", hold_diff == 1)
	record.call("AdaptiveEngine baja por demora (anti-frustracion)", slow_diff == 1)
	record.call("AdaptiveEngine baja tras errores consecutivos", err1 == 1 and err2 == 0)

	# 4. DiagnosticEngine
	var attempts: Array[AttemptRecord] = [
		AttemptRecord.create("suma", "a1", "band_4", 0, true, 4.0),
		AttemptRecord.create("suma", "a2", "band_4", 0, true, 4.5),
		AttemptRecord.create("resta", "a3", "band_4", 0, false, 8.0),
		AttemptRecord.create("resta", "a4", "band_4", 0, false, 9.0),
	]
	var report := DiagnosticEngine.analyze(attempts, band4.get_topic_labels_map())
	var weak: Array = report.get("weak_topics", [])
	record.call("DiagnosticEngine detecta tema debil dinamico", weak.has("resta") and not weak.has("suma"))

	# 5. Persistencia atomica y union monotonica
	var temp_path := "user://saves/_smoke_test_storage.json"
	var err_save1 := JsonStorageService.save_json_atomic(temp_path, {"v": 1, "items": [1, 2]})
	var err_save2 := JsonStorageService.save_json_atomic(temp_path, {"v": 2, "items": [1, 2, 3]})
	var loaded := JsonStorageService.load_json_with_fallback(temp_path)
	var bak_exists := FileAccess.file_exists(temp_path + ".bak")
	var merged := JsonStorageService.merge_unique_ints([3, 1], [2, 3, 4])
	_cleanup_smoke_file(temp_path)
	record.call("JsonStorageService escritura atomica y .bak", err_save1 == OK and err_save2 == OK and int(loaded.get("v", 0)) == 2 and bak_exists)
	record.call("JsonStorageService union monotonica", merged == [1, 2, 3, 4])

	# 6. Checks de autoloads opcionales (cuando corre dentro de escena principal)
	if persistence_svc != null:
		var prof := PlayerProfile.create_default("_smoke_profile", "Tester")
		prof.collectibles_owned = [1, 2]
		persistence_svc.call("save_profile", prof)
		var shrunk := PlayerProfile.create_default("_smoke_profile", "Tester")
		shrunk.collectibles_owned = [2]
		persistence_svc.call("save_profile", shrunk)
		var reloaded := persistence_svc.call("load_profile", "_smoke_profile") as PlayerProfile
		var prof_path := str(persistence_svc.call("get_profile_path", "_smoke_profile"))
		_cleanup_smoke_file(prof_path)
		record.call("PersistenceService protege coleccion anti-encogimiento", reloaded.collectibles_owned == [1, 2])

	if audio_mgr != null:
		var buses_ok := (
			AudioServer.get_bus_index("Master") != -1
			and AudioServer.get_bus_index("Music") != -1
			and AudioServer.get_bus_index("Voice") != -1
			and AudioServer.get_bus_index("SFX") != -1
		)
		var test_cfg := "user://_smoke_audio.cfg"
		var prev_vol := float(audio_mgr.call("get_bus_volume", "Master"))
		audio_mgr.call("set_bus_volume", "Master", 0.65, false)
		var cfg_err := int(audio_mgr.call("save_audio_config", test_cfg))
		audio_mgr.call("set_bus_volume", "Master", 0.25, false)
		audio_mgr.call("load_audio_config", test_cfg)
		var restored := float(audio_mgr.call("get_bus_volume", "Master"))
		audio_mgr.call("set_bus_volume", "Master", prev_vol, false)
		if FileAccess.file_exists(test_cfg):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(test_cfg))
		record.call("AudioManager buses y ConfigFile", buses_ok and cfg_err == OK and absf(restored - 0.65) < 0.02)

	return {"passed": int(stats["passed"]), "failed": int(stats["failed"]), "details": details}


static func _cleanup_smoke_file(res_or_user_path: String) -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		var full: String = res_or_user_path + suffix
		if FileAccess.file_exists(full):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(full))
