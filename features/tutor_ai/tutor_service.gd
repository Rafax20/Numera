class_name TutorService
extends RefCounted

## Tutor Mia 100% offline deterministico + contrato opcional para proxy IA HTTPS externo.


static func build_local_guidance(question: QuestionData, student_answer: String = "") -> Dictionary:
	if question == null:
		return {
			"source": "local_offline",
			"title": "Tutor Mia - Sin pregunta activa",
			"steps": ["Selecciona un tema para revisar un ejemplo guiado paso a paso."] as Array[String],
			"hint": "",
			"explanation": "",
			"tip": "Siempre puedes practicar sin conexion.",
		}

	var steps: Array[String] = []
	var meta: Dictionary = question.metadata
	if meta.has("a1") and meta.has("b1") and meta.has("a2"):
		var a1: int = int(meta.get("a1", 0))
		var b1: int = int(meta.get("b1", 0))
		var a2: int = int(meta.get("a2", 0))
		var ua: String = str(meta.get("unit_a", "unidades"))
		var ub: String = str(meta.get("unit_b", "piezas"))
		if a1 > 0 and b1 > 0 and a2 > 0 and (b1 % a1 == 0):
			var unit_val: int = int(b1 / a1)
			steps.append("Paso 1 (Datos): %d %s equivalen a %d %s." % [a1, ua, b1, ub])
			steps.append("Paso 2 (Valor unitario): Divide %d / %d = %d %s por cada unidad." % [b1, a1, unit_val, ub])
			steps.append("Paso 3 (Escalado): Multiplica %d x %d = %d %s." % [unit_val, a2, unit_val * a2, ub])

	if steps.is_empty():
		steps.append("Paso 1 (Lectura): Identifica los numeros clave en '%s'." % question.prompt)
		if not question.hint.is_empty():
			steps.append("Paso 2 (Estrategia): %s" % question.hint)
		else:
			steps.append("Paso 2 (Estrategia): Descompone el calculo en partes mas simples.")
		if not question.explanation.is_empty():
			steps.append("Paso 3 (Verificacion): %s" % question.explanation)
		else:
			steps.append("Paso 3 (Verificacion): Resultado esperado: %s." % question.get_correct_answer_text())

	var tip: String = "Comprueba tu respuesta sustituyendola en el enunciado."
	var clean_ans: String = student_answer.strip_edges()
	if not clean_ans.is_empty():
		if clean_ans == question.get_correct_answer_text():
			tip = "Tu respuesta (%s) coincide! Sigue aplicando esta estrategia." % clean_ans
		else:
			tip = "Tu intento fue %s, pero la solucion exacta es %s. Revisa el Paso 2." % [
				clean_ans,
				question.get_correct_answer_text(),
			]

	return {
		"source": "local_offline",
		"title": "Guia paso a paso - %s" % question.topic_id.capitalize(),
		"steps": steps,
		"hint": question.hint,
		"explanation": question.explanation,
		"tip": tip,
	}


static func build_topic_guide(
	topic_id: String,
	topic_label: String,
	sample_questions: Array[QuestionData]
) -> Dictionary:
	var steps: Array[String] = []
	var label: String = topic_label if not topic_label.is_empty() else topic_id.capitalize()
	steps.append("Enfoque de %s: lee cada enunciado con calma antes de responder." % label)
	if sample_questions.is_empty():
		steps.append("Aun no hay ejemplos cargados para este tema en la banda activa.")
		steps.append("Cambia de banda en el selector para explorar otros temas.")
	else:
		var q0: QuestionData = sample_questions[0]
		var g0: Dictionary = build_local_guidance(q0)
		steps.append("Ejemplo guiado: %s -> %s" % [q0.prompt, q0.get_correct_answer_text()])
		var g_steps: Array = g0.get("steps", []) as Array
		for s: Variant in g_steps:
			steps.append(str(s))
	return {
		"source": "local_offline",
		"topic_id": topic_id,
		"title": "Guia de %s" % label,
		"steps": steps,
		"tip": "Usa el boton 'Pista' o la Pizarra cuando aparezca un reto nuevo.",
	}


static func is_external_proxy_configured(proxy_url: String, offline_only: bool) -> bool:
	if offline_only:
		return false
	var clean_url: String = proxy_url.strip_edges()
	return clean_url.begins_with("https://") and clean_url.length() > 12


static func build_proxy_payload(question: QuestionData, student_answer: String = "") -> Dictionary:
	if question == null:
		return {}
	return {
		"mode": "math_tutor_hint",
		"level_band": question.level_band,
		"topic_id": question.topic_id,
		"difficulty": question.difficulty,
		"prompt": question.prompt,
		"correct_answer": question.get_correct_answer_text(),
		"student_answer": student_answer.strip_edges().left(64),
		"hint": question.hint,
	}
