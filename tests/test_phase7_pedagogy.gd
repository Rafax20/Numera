class_name TestPhase7Pedagogy
extends RefCounted

## Pruebas automatizadas de Fase 7: analitica dinamica, CSV, tutoriales offline y Tutor Mia.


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

	# 1. AnalyticsService con temas personalizados (agnostico a la asignatura)
	var prof: PlayerProfile = PlayerProfile.create_default("_smoke_panel", "Docente Demo")
	prof.coins = 75
	prof.collectibles_owned = [1, 2, 3]
	prof.achievements_owned = [1]
	var attempts: Array[AttemptRecord] = [
		AttemptRecord.create("geometria_demo", "g1", "band_4", 1, true, 4.0, "balance_scale"),
		AttemptRecord.create("geometria_demo", "g2", "band_4", 1, true, 5.0, "arcade_targets"),
		AttemptRecord.create("fracciones_demo", "f1", "band_4", 1, false, 9.0, "lab_builder"),
		AttemptRecord.create("fracciones_demo", "f2", "band_4", 1, false, 11.0, "lab_builder"),
	]
	for a: AttemptRecord in attempts:
		prof.append_attempt(a)

	var labels: Dictionary = {
		"geometria_demo": "Geometria Demo",
		"fracciones_demo": "Fracciones Demo",
	}
	var report: Dictionary = AnalyticsService.build_profile_report(prof, labels, "band_4")
	var diag: Dictionary = report.get("diagnostic", {}) as Dictionary
	var weak: Array = diag.get("weak_topics", []) as Array
	var rows: Array = report.get("per_topic_rows", []) as Array
	var csv_text: String = AnalyticsService.export_report_csv(prof, report)
	var analytics_ok: bool = int(report.get("total_attempts", 0)) == 4
	analytics_ok = analytics_ok and is_equal_approx(float(report.get("accuracy_pct", 0.0)), 50.0)
	analytics_ok = analytics_ok and rows.size() == 2 and weak.has("fracciones_demo") and not weak.has("geometria_demo")
	analytics_ok = analytics_ok and csv_text.contains("fracciones_demo,Fracciones Demo,0,2,2,0.0,10.00")
	record.call("AnalyticsService calcula KPIs, temas debiles dinamicos y exporta CSV ASCII", analytics_ok)

	# 2. TutorService offline (aritmetica + regla_de_tres) y validacion proxy HTTPS opcional
	var q_arith: QuestionData = QuestionData.from_dict({
		"id": "t_a1", "level_band": "band_1", "topic_id": "suma", "difficulty": 0,
		"question_type": "multiple_choice", "prompt": "7 + 5", "correct_answer": "12",
		"distractors": ["10", "11", "13"], "hint": "Suma 3 para llegar a 10 y agrega 2.", "explanation": "7 + 5 = 12.",
	})
	var q_r3: QuestionData = QuestionData.from_dict({
		"id": "t_r3", "level_band": "band_4", "topic_id": "regla_de_tres", "difficulty": 0,
		"question_type": "multiple_choice", "prompt": "2 cajas -> 8 fosiles. 5 cajas?", "correct_answer": "20",
		"distractors": ["16", "24", "18"], "hint": "Calcula 1 caja.", "explanation": "4 x 5 = 20.",
		"metadata": {"a1": 2, "b1": 8, "a2": 5, "unit_a": "cajas", "unit_b": "fosiles"},
	})
	var g_arith: Dictionary = TutorService.build_local_guidance(q_arith, "10")
	var g_r3: Dictionary = TutorService.build_local_guidance(q_r3, "20")
	var r3_steps: Array = g_r3.get("steps", []) as Array
	var payload: Dictionary = TutorService.build_proxy_payload(q_arith, "10")
	var tutor_ok: bool = str(g_arith.get("source", "")) == "local_offline" and (g_arith.get("steps", []) as Array).size() == 3
	tutor_ok = tutor_ok and r3_steps.size() == 3 and str(r3_steps[1]).contains("8 / 2 = 4")
	tutor_ok = tutor_ok and not TutorService.is_external_proxy_configured("https://example.org/tutor", true)
	tutor_ok = tutor_ok and not TutorService.is_external_proxy_configured("http://insecure.org/tutor", false)
	tutor_ok = tutor_ok and TutorService.is_external_proxy_configured("https://example.org/tutor", false)
	tutor_ok = tutor_ok and payload.has("prompt") and not payload.has("api_key") and not payload.has("token")
	record.call("TutorService genera guias offline (incl. regla de tres) y valida proxy HTTPS sin secretos", tutor_ok)

	# 3. TutorialCatalogService: 3 guias base + dinamicas por banda
	var core_tuts: Array[Dictionary] = TutorialCatalogService.get_core_tutorials()
	var test_band: BandDefinition = BandDefinition.from_dict({
		"band_id": "band_test",
		"topics": [{"topic_id": "suma", "label": "Suma"}, {"topic_id": "logica", "label": "Logica"}],
	})
	var topic_tuts: Array[Dictionary] = TutorialCatalogService.build_topic_tutorials(test_band, [q_arith])
	var tut_ok: bool = core_tuts.size() == 3 and topic_tuts.size() == 2
	record.call("TutorialCatalogService expone 3 guias base y guias dinamicas por banda", tut_ok)

	# 4. Carga e instanciacion como Node (sin acoplamiento a autoloads en --script) + MOUSE_FILTER_IGNORE
	var scene_paths: Array[String] = [
		"res://features/teacher_panel/teacher_panel.tscn",
		"res://features/tutorials/tutorials_scene.tscn",
		"res://features/tutor_ai/tutor_assistant_modal.tscn",
	]
	var bad_nodes: Array[String] = []
	var all_loaded: bool = true
	for spath: String in scene_paths:
		var packed: PackedScene = load(spath) as PackedScene
		if packed == null:
			all_loaded = false
			bad_nodes.append("No cargo: " + spath)
			continue
		var inst: Node = packed.instantiate()
		if inst == null:
			all_loaded = false
			bad_nodes.append("No instancio: " + spath)
			continue
		_check_button_children(inst, spath.get_file(), bad_nodes)
		inst.free()
	record.call("Las 3 escenas de Fase 7 cargan limpias y cumplen MOUSE_FILTER_IGNORE", all_loaded and bad_nodes.is_empty(), ", ".join(bad_nodes))

	return {"passed": int(stats["passed"]), "failed": int(stats["failed"]), "details": details}


static func _check_button_children(node: Node, scene_label: String, bad_nodes: Array[String]) -> void:
	if node is BaseButton:
		for child: Node in node.get_children():
			if child is Label or child is TextureRect or child is RichTextLabel:
				if (child as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
					bad_nodes.append("%s:%s" % [scene_label, child.name])
	for child: Node in node.get_children():
		_check_button_children(child, scene_label, bad_nodes)
