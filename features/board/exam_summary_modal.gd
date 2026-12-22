class_name ExamSummaryModal
extends Control

## Resumen final del Examen de la Meta con desglose por pregunta.

signal continue_pressed

const COLOR_PASS: Color = Color(0.45, 0.92, 0.65, 1.0)
const COLOR_FAIL: Color = Color(0.98, 0.56, 0.42, 1.0)

@onready var title_label: Label = $Center/Card/VBox/TitleLabel
@onready var score_label: Label = $Center/Card/VBox/ScoreLabel
@onready var reward_label: Label = $Center/Card/VBox/RewardLabel
@onready var breakdown_list: VBoxContainer = $Center/Card/VBox/Scroll/BreakdownList
@onready var continue_button: Button = $Center/Card/VBox/ContinueButton


func _ready() -> void:
	visible = false
	if continue_button != null:
		continue_button.pressed.connect(_on_continue_pressed)


func show_summary(
	passed: bool,
	correct_count: int,
	total_count: int,
	reward_coins: int,
	history: Array[Dictionary]
) -> void:
	if title_label != null:
		title_label.text = "Examen Aprobado!" if passed else "Sigue Intentando"
		title_label.add_theme_color_override("font_color", COLOR_PASS if passed else COLOR_FAIL)
	if score_label != null:
		score_label.text = "Resultado: %d / %d aciertos" % [correct_count, total_count]
	if reward_label != null:
		if passed:
			var bonus_note: String = " (incluye bono perfecto!)" if correct_count == total_count else ""
			reward_label.text = "Recompensa: +%d monedas%s" % [reward_coins, bonus_note]
			reward_label.visible = true
		else:
			reward_label.text = "Necesitas al menos %d aciertos para superar el Valle. Retrocedes para practicar y volver a intentarlo." % BoardLogicService.EXAM_PASS_SCORE
			reward_label.visible = true

	if breakdown_list != null:
		for child: Node in breakdown_list.get_children():
			child.queue_free()
		for i: int in range(history.size()):
			var entry: Dictionary = history[i]
			var is_ok: bool = bool(entry.get("is_correct", false))
			var prompt_text: String = str(entry.get("prompt", ""))
			var correct_ans: String = str(entry.get("correct_answer", ""))
			var row: Label = Label.new()
			row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			row.add_theme_font_size_override("font_size", 16)
			if is_ok:
				row.text = "P%d: %s [Correcto]" % [i + 1, prompt_text]
				row.add_theme_color_override("font_color", COLOR_PASS)
			else:
				row.text = "P%d: %s [Incorrecto - Correcta: %s]" % [i + 1, prompt_text, correct_ans]
				row.add_theme_color_override("font_color", COLOR_FAIL)
			breakdown_list.add_child(row)

	visible = true


func _on_continue_pressed() -> void:
	visible = false
	continue_pressed.emit()
