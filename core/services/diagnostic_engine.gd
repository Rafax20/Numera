class_name DiagnosticEngine
extends RefCounted

## Arbol de decision diagnostico agnostico a la asignatura y basado en topic_id.


static func analyze(attempts: Array[AttemptRecord], topic_labels: Dictionary = {}) -> Dictionary:
	var total := attempts.size()
	if total == 0:
		return {
			"title": "Sin registros de actividad",
			"level": "neutral",
			"diagnosis": "Aun no hay intentos registrados en este perfil.",
			"recommendation": "Inicia una partida en el tablero para comenzar a generar metricas.",
			"weak_topics": [] as Array[String],
			"per_topic": {},
			"accuracy_pct": 0.0,
			"avg_time_sec": 0.0,
		}

	var correct_count := 0
	var total_time := 0.0
	var per_topic: Dictionary = {}

	for rec in attempts:
		if rec.is_correct:
			correct_count += 1
		total_time += rec.response_time_sec

		var tid := rec.topic_id if not rec.topic_id.is_empty() else "general"
		if not per_topic.has(tid):
			per_topic[tid] = {
				"correct": 0,
				"mistakes": 0,
				"total_time": 0.0,
				"avg_time_sec": 0.0,
				"accuracy_pct": 0.0,
				"label": str(topic_labels.get(tid, tid.capitalize())),
			}
		var bucket: Dictionary = per_topic[tid]
		if rec.is_correct:
			bucket["correct"] = int(bucket["correct"]) + 1
		else:
			bucket["mistakes"] = int(bucket["mistakes"]) + 1
		bucket["total_time"] = float(bucket["total_time"]) + rec.response_time_sec

	var weak_topics: Array[String] = []
	for tid_key in per_topic.keys():
		var tid := str(tid_key)
		var bucket: Dictionary = per_topic[tid]
		var count := int(bucket["correct"]) + int(bucket["mistakes"])
		if count > 0:
			var pct := (float(bucket["correct"]) / float(count)) * 100.0
			bucket["accuracy_pct"] = snappedf(pct, 0.1)
			bucket["avg_time_sec"] = snappedf(float(bucket["total_time"]) / float(count), 0.01)
			if count >= 2 and pct < 50.0:
				weak_topics.append(tid)

	var accuracy_pct := (float(correct_count) / float(total)) * 100.0
	var avg_time := total_time / float(total)

	var title := ""
	var level := ""
	var diagnosis := ""
	var recommendation := ""

	if accuracy_pct >= 75.0:
		if avg_time <= 6.0:
			title = "Dominio sobresaliente y fluido"
			level = "excelente"
			diagnosis = "Alta precision y buena velocidad de resolucion."
			recommendation = "Listo para subir de dificultad o explorar el siguiente nivel."
		else:
			title = "Alta precision con ritmo pausado"
			level = "bueno"
			diagnosis = "Comprende los conceptos correctamente pero requiere mas tiempo de calculo."
			recommendation = "Practicar retos agiles para ganar fluidez sin perder precision."
	elif accuracy_pct >= 50.0:
		if avg_time <= 5.0:
			title = "Patron de impulsividad"
			level = "atencion"
			diagnosis = "Responde muy rapido pero comete errores evitables."
			recommendation = "Hacer una breve pausa para verificar el resultado antes de confirmar."
		else:
			title = "Consolidacion en proceso"
			level = "regular"
			diagnosis = "Comprende parte de los temas pero presenta dudas puntuales."
			recommendation = "Reforzar los temas con menor porcentaje de acierto."
	else:
		if avg_time >= 15.0:
			title = "Alerta de sobrecarga cognitiva"
			level = "critico"
			diagnosis = "Tarda mucho en responder y acumula varios errores."
			recommendation = "Bajar a la dificultad base o repasar el tema prerrequisito con la pizarra."
		elif avg_time <= 4.0:
			title = "Respuestas apresuradas"
			level = "critico"
			diagnosis = "Respuestas muy rapidas con bajo acierto."
			recommendation = "Fomentar lectura calmada del enunciado antes de elegir."
		else:
			title = "Dificultad operativa general"
			level = "bajo"
			diagnosis = "Indice de acierto bajo a ritmo regular."
			recommendation = "Priorizar ejercicios guiados paso a paso antes de avanzar."

	if not weak_topics.is_empty():
		var weak_labels: Array[String] = []
		for tid in weak_topics:
			weak_labels.append(str(topic_labels.get(tid, tid.capitalize())))
		recommendation += " Refuerzo sugerido en: " + ", ".join(weak_labels) + "."

	return {
		"title": title,
		"level": level,
		"diagnosis": diagnosis,
		"recommendation": recommendation,
		"weak_topics": weak_topics,
		"per_topic": per_topic,
		"accuracy_pct": snappedf(accuracy_pct, 0.1),
		"avg_time_sec": snappedf(avg_time, 0.01),
	}
