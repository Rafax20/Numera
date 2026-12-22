extends Control

## Escena puente de Fase 3 antes del Tablero 2.5D real (Fase 4).

@onready var info_label: RichTextLabel = $Center/Card/VBox/InfoLabel
@onready var back_button: Button = $Center/Card/VBox/BackButton


func _ready() -> void:
	if back_button != null:
		back_button.pressed.connect(_on_back_pressed)
	_render_session_info()


func _render_session_info() -> void:
	if info_label == null:
		return
	var profile: PlayerProfile = SessionManager.current_profile
	var band: BandDefinition = ContentRepository.get_band(profile.active_band_id)
	var topics: Array[String] = [profile.active_topic_id]
	if band != null and profile.practice_mode == "acumulativo":
		topics = band.get_cumulative_topics(profile.active_topic_id)
	var filtered: Array[QuestionData] = ContentRepository.get_questions(topics)
	var band_title: String = band.display_name if band != null else profile.active_band_id
	var lines: Array[String] = [
		"Perfil activo: %s" % profile.display_name,
		"Banda seleccionada: %s (%s)" % [band_title, profile.active_band_id],
		"Tema principal: %s" % profile.active_topic_id,
		"Submodo: %s" % profile.practice_mode,
		"Temas incluidos: %s" % ", ".join(topics),
		"Preguntas activas en esta sesion: %d" % filtered.size(),
		"Huella de banco (SHA-256): %s" % ContentRepository.get_curriculum_fingerprint(),
		"Estado: Puente temporal - El tablero 2.5D se construye en Fase 4.",
	]
	info_label.text = "\n".join(lines)


func _on_back_pressed() -> void:
	SceneRouter.go_back("res://features/menu/main_menu.tscn", true)
