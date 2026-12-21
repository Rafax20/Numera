extends Node

## Autoload 4/7: Motor adaptativo de dificultad y puente al diagnostico dinamico.

enum Difficulty { EASY = 0, MEDIUM = 1, HARD = 2 }

var fast_threshold_sec: float = 5.0
var slow_threshold_sec: float = 11.0
var max_consecutive_errors: int = 2

var consecutive_slow_answers: int = 0
var consecutive_errors: int = 0


func configure_for_band(band: BandDefinition) -> void:
	if band == null:
		return
	fast_threshold_sec = maxf(1.0, band.fast_threshold_sec)
	slow_threshold_sec = maxf(fast_threshold_sec + 1.0, band.slow_threshold_sec)
	max_consecutive_errors = maxi(1, band.max_consecutive_errors)


func evaluate_performance(current_difficulty: int, is_correct: bool, elapsed_sec: float) -> int:
	var diff := clampi(current_difficulty, Difficulty.EASY, Difficulty.HARD)

	if elapsed_sec >= slow_threshold_sec:
		consecutive_slow_answers += 1
		if diff > Difficulty.EASY:
			return diff - 1
		return Difficulty.EASY

	consecutive_slow_answers = 0

	if is_correct:
		consecutive_errors = 0
		if elapsed_sec <= fast_threshold_sec and diff < Difficulty.HARD:
			return diff + 1
		return diff

	consecutive_errors += 1
	if diff == Difficulty.HARD:
		return Difficulty.MEDIUM
	if diff == Difficulty.MEDIUM and consecutive_errors >= max_consecutive_errors:
		return Difficulty.EASY
	return diff


func evaluate_attempt(current_difficulty: int, attempt: AttemptRecord) -> int:
	if attempt == null:
		return clampi(current_difficulty, Difficulty.EASY, Difficulty.HARD)
	return evaluate_performance(current_difficulty, attempt.is_correct, attempt.response_time_sec)


func reset_session_metrics() -> void:
	consecutive_slow_answers = 0
	consecutive_errors = 0


func analyze_history(attempts: Array[AttemptRecord], topic_labels: Dictionary = {}) -> Dictionary:
	return DiagnosticEngine.analyze(attempts, topic_labels)
