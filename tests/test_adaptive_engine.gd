class_name TestAdaptiveEngine
extends RefCounted

## Pruebas automatizadas de Fase 2: reglas adaptativas por banda y arbol diagnostico.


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

	var engine_script: GDScript = load("res://core/autoloads/adaptive_engine.gd") as GDScript
	var engine: Node = engine_script.new()

	var band1 := BandDefinition.from_dict({
		"band_id": "band_1",
		"adaptive_thresholds": {"fast_threshold_sec": 7.0, "slow_threshold_sec": 15.0, "max_consecutive_errors": 2},
	})
	var band4 := BandDefinition.from_dict({
		"band_id": "band_4",
		"adaptive_thresholds": {"fast_threshold_sec": 5.0, "slow_threshold_sec": 11.0, "max_consecutive_errors": 2},
	})

	# Configuracion por banda
	engine.call("configure_for_band", band1)
	var b1_fast_ok: bool = int(engine.call("evaluate_performance", 0, true, 6.5)) == 1
	engine.call("configure_for_band", band4)
	var b4_hold_at_6_5: bool = int(engine.call("evaluate_performance", 0, true, 6.5)) == 0
	record.call("AdaptiveEngine usa umbrales especificos por banda", b1_fast_ok and b4_hold_at_6_5)

	# Aceleracion 0 -> 1 -> 2 y tope en 2
	engine.call("reset_session_metrics")
	var d1: int = int(engine.call("evaluate_performance", 0, true, 3.0))
	var d2: int = int(engine.call("evaluate_performance", d1, true, 3.5))
	var d3: int = int(engine.call("evaluate_performance", d2, true, 2.0))
	record.call("AdaptiveEngine acelera 0->1->2 con tope en 2", d1 == 1 and d2 == 2 and d3 == 2)

	# Anti-frustracion por demora incluso con acierto y tope minimo en 0
	engine.call("reset_session_metrics")
	var s1: int = int(engine.call("evaluate_performance", 2, true, 12.0))
	var s2: int = int(engine.call("evaluate_performance", s1, true, 13.0))
	var s3: int = int(engine.call("evaluate_performance", s2, true, 20.0))
	record.call("AdaptiveEngine baja por demora hasta tope 0", s1 == 1 and s2 == 0 and s3 == 0)

	# Descenso por errores y reinicio de racha al acertar
	engine.call("reset_session_metrics")
	var h_err: int = int(engine.call("evaluate_performance", 2, false, 4.0))
	engine.call("reset_session_metrics")
	var m_err1: int = int(engine.call("evaluate_performance", 1, false, 4.0))
	var m_reset: int = int(engine.call("evaluate_performance", 1, true, 7.0))
	var m_err_after_reset: int = int(engine.call("evaluate_performance", 1, false, 4.0))
	var m_err2: int = int(engine.call("evaluate_performance", 1, false, 4.0))
	record.call(
		"AdaptiveEngine gestiona rachas de error y reinicio",
		h_err == 1 and m_err1 == 1 and m_reset == 1 and m_err_after_reset == 1 and m_err2 == 0
	)

	# DiagnosticEngine: perfiles clave
	var labels: Dictionary = {"suma": "Suma", "resta": "Resta", "division": "Division"}
	var empty_list: Array[AttemptRecord] = []
	var rep_neutral: Dictionary = DiagnosticEngine.analyze(empty_list, labels)
	record.call("DiagnosticEngine perfil neutral sin intentos", str(rep_neutral.get("level", "")) == "neutral")

	var exc_list: Array[AttemptRecord] = [
		AttemptRecord.create("suma", "q1", "band_4", 0, true, 3.0),
		AttemptRecord.create("suma", "q2", "band_4", 0, true, 4.0),
	]
	var rep_exc: Dictionary = DiagnosticEngine.analyze(exc_list, labels)
	record.call("DiagnosticEngine perfil excelente", str(rep_exc.get("level", "")) == "excelente")

	var slow_list: Array[AttemptRecord] = [
		AttemptRecord.create("suma", "q1", "band_4", 0, true, 8.0),
		AttemptRecord.create("suma", "q2", "band_4", 0, true, 9.0),
	]
	var rep_good: Dictionary = DiagnosticEngine.analyze(slow_list, labels)
	record.call("DiagnosticEngine perfil bueno (pausado)", str(rep_good.get("level", "")) == "bueno")

	var imp_list: Array[AttemptRecord] = [
		AttemptRecord.create("resta", "q1", "band_4", 1, true, 2.0),
		AttemptRecord.create("resta", "q2", "band_4", 1, false, 3.0),
	]
	var rep_imp: Dictionary = DiagnosticEngine.analyze(imp_list, labels)
	record.call("DiagnosticEngine perfil atencion (impulsividad)", str(rep_imp.get("level", "")) == "atencion")

	var crit_list: Array[AttemptRecord] = [
		AttemptRecord.create("division", "q1", "band_4", 1, false, 18.0),
		AttemptRecord.create("division", "q2", "band_4", 1, false, 16.0),
	]
	var rep_crit: Dictionary = DiagnosticEngine.analyze(crit_list, labels)
	var weak: Array = rep_crit.get("weak_topics", []) as Array
	record.call("DiagnosticEngine perfil critico + tema debil", str(rep_crit.get("level", "")) == "critico" and weak.has("division"))

	engine.free()
	return {"passed": int(stats["passed"]), "failed": int(stats["failed"]), "details": details}
