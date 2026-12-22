class_name TutorialCatalogService
extends RefCounted

## Catalogo offline de guias interactivas base y guias dinamicas por tema curricular.


static func get_core_tutorials() -> Array[Dictionary]:
	return [
		{
			"id": "board_basics",
			"title": "Guia 1: Recorrido del Valle 2.5D",
			"summary": "Como avanzar con el dado 3D, asegurar casillas y tomar el atajo.",
			"steps": [
				"Pulsa 'Lanzar Dado' para tirar el dado 3D y mover tu ficha por el sendero.",
				"Cada casilla abre uno de los 7 minijuegos del Valle Prehistorico.",
				"En la casilla 12 el puente te reta con Compuertas del Atajo para acortar el camino.",
				"Al llegar al Arco del Valle superas el recorrido aprobando 4 de 5 preguntas.",
			] as Array[String],
			"tip": "Si cierras el juego a mitad de un reto, Numera guarda tu casilla y lo retoma al volver.",
			"check_question": {
				"prompt": "Cuantas respuestas correctas necesitas en el Examen Final para aprobar?",
				"options": ["2 de 5", "3 de 5", "4 de 5", "5 de 5 obligatorias"] as Array[String],
				"correct": "4 de 5",
				"explanation": "Apruebas con 4 o 5 aciertos. Si logras 5/5 recibes un bono extra de monedas.",
			},
		},
		{
			"id": "adaptive_difficulty",
			"title": "Guia 2: Dificultad Adaptativa",
			"summary": "Como Numera ajusta el desafio a tu ritmo sin penalizar la calma.",
			"steps": [
				"Cada banda curricular (level_band) aisla sus preguntas y sus propios umbrales de tiempo.",
				"Si aciertas rapido, la dificultad sube gradualmente (Facil -> Media -> Dificil).",
				"Si tardas demasiado o acumulas errores seguidos, baja un nivel para evitar frustracion.",
				"Puedes usar el boton 'Pista' y la Pizarra borrador sin perder vidas.",
			] as Array[String],
			"tip": "No te apresures: comprender el metodo es mejor que adivinar rapido.",
			"check_question": {
				"prompt": "Que hace Numera si tardas mas del tiempo limite recomendado?",
				"options": ["Borra tu perfil", "Baja la dificultad un nivel", "Cierra el juego", "Quita monedas"] as Array[String],
				"correct": "Baja la dificultad un nivel",
				"explanation": "El motor adaptativo prioriza el aprendizaje sin frustracion.",
			},
		},
		{
			"id": "minigames_guide",
			"title": "Guia 3: Los 7 Arquetipos y la Pizarra",
			"summary": "Atajos de teclado y uso inteligente de herramientas en cada minijuego.",
			"steps": [
				"Objetivos del Valle y Compuertas del Atajo aceptan atajos numericos (1-4 y 1-3).",
				"Cinta Clasificadora responde a las flechas Izquierda/Derecha o teclas A/D.",
				"Balanza, Expedicion y Laboratorio incluyen una Pizarra flotante para hacer cuentas.",
				"En Laboratorio de Proporciones primero hallas el valor de 1 unidad y luego escalas.",
			] as Array[String],
			"tip": "Puedes abrir la Pizarra y probar trazos en crema, ambar o verde cuando lo necesites.",
			"check_question": {
				"prompt": "Que teclas puedes usar en Cinta Clasificadora para enviar cajas a las tolvas?",
				"options": ["Q y E", "Flechas Izquierda / Derecha", "F1 y F2", "Espacio y Esc"] as Array[String],
				"correct": "Flechas Izquierda / Derecha",
				"explanation": "Tambien funcionan las teclas A y D ademas de hacer clic en los botones.",
			},
		},
	]


static func build_topic_tutorials(
	band: BandDefinition,
	questions: Array[QuestionData]
) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if band == null:
		return result

	for topic_entry: Dictionary in band.topics:
		var tid: String = str(topic_entry.get("topic_id", "")).strip_edges().to_lower()
		if tid.is_empty():
			continue
		var label: String = band.get_topic_label(tid)
		var samples: Array[QuestionData] = []
		for q: QuestionData in questions:
			if q != null and q.topic_id == tid:
				samples.append(q)
		var guide: Dictionary = TutorService.build_topic_guide(tid, label, samples)
		var check_q: Dictionary = {}
		if not samples.is_empty():
			var sample_q: QuestionData = samples[0]
			check_q = {
				"prompt": sample_q.prompt,
				"options": sample_q.get_shuffled_options(),
				"correct": sample_q.get_correct_answer_text(),
				"explanation": sample_q.explanation if not sample_q.explanation.is_empty() else sample_q.hint,
			}
		else:
			check_q = {
				"prompt": "No hay preguntas cargadas aun para %s." % label,
				"options": ["Entendido"] as Array[String],
				"correct": "Entendido",
				"explanation": "Carga una banda con preguntas de este tema.",
			}
		result.append({
			"id": "topic_" + tid,
			"topic_id": tid,
			"title": "Tema: %s" % label,
			"summary": "Guia practica offline generada por Mia para %s." % label,
			"steps": guide.get("steps", [] as Array[String]),
			"tip": str(guide.get("tip", "Usa la Pizarra si deseas comprobar tu calculo.")),
			"check_question": check_q,
		})
	return result
