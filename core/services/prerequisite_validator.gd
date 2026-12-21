class_name PrerequisiteValidator
extends RefCounted

## Selecciona preguntas diagnosticas aisladas dentro de la misma banda para validar prerrequisitos.


static func get_pending_prerequisites(
	band: BandDefinition,
	topic_id: String,
	unlocked_in_band: Array[String]
) -> Array[String]:
	var pending: Array[String] = []
	if band == null:
		return pending
	var prereqs := band.get_topic_prerequisites(topic_id)
	for req_id in prereqs:
		if not unlocked_in_band.has(req_id):
			pending.append(req_id)
	return pending


static func build_diagnostic_queue(
	band: BandDefinition,
	topic_id: String,
	unlocked_in_band: Array[String],
	band_questions: Array[QuestionData]
) -> Array[QuestionData]:
	var queue: Array[QuestionData] = []
	var pending := get_pending_prerequisites(band, topic_id, unlocked_in_band)
	if pending.is_empty():
		return queue

	for req_id in pending:
		var chosen := _pick_easiest_question_for_topic(band.band_id, req_id, band_questions)
		if chosen != null:
			queue.append(chosen)
	return queue


static func _pick_easiest_question_for_topic(
	band_id: String,
	topic_id: String,
	band_questions: Array[QuestionData]
) -> QuestionData:
	var easy_pool: Array[QuestionData] = []
	var fallback_pool: Array[QuestionData] = []

	for q in band_questions:
		if q == null or not q.is_valid():
			continue
		if q.level_band != band_id or q.topic_id != topic_id:
			continue
		if q.difficulty == 0:
			easy_pool.append(q)
		else:
			fallback_pool.append(q)

	if not easy_pool.is_empty():
		easy_pool.shuffle()
		return easy_pool[0]

	if not fallback_pool.is_empty():
		fallback_pool.sort_custom(func(a: QuestionData, b: QuestionData) -> bool:
			return a.difficulty < b.difficulty
		)
		var min_diff := fallback_pool[0].difficulty
		var lowest: Array[QuestionData] = []
		for q in fallback_pool:
			if q.difficulty == min_diff:
				lowest.append(q)
		lowest.shuffle()
		return lowest[0]

	return null
