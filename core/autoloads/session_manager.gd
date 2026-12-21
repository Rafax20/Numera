extends Node

## Autoload 2/7: Estado del perfil activo y seleccion de banda/tema/submodo.

signal profile_changed(profile: PlayerProfile)
signal selection_changed(band_id: String, topic_id: String, mode: String)
signal session_reset

var current_profile: PlayerProfile = PlayerProfile.create_default("default", "Jugador")
var is_cloud_connected: bool = false


func start_local_session(profile: PlayerProfile) -> void:
	if profile == null:
		current_profile = PlayerProfile.create_default("default", "Jugador")
	else:
		current_profile = profile
	is_cloud_connected = false
	profile_changed.emit(current_profile)


func set_practice_selection(band_id: String, topic_id: String, mode: String = "solo") -> void:
	var clean_band := band_id.strip_edges()
	var clean_topic := topic_id.strip_edges().to_lower()
	var clean_mode := mode.strip_edges().to_lower()
	if clean_mode not in ["solo", "acumulativo"]:
		clean_mode = "solo"
	current_profile.active_band_id = clean_band
	current_profile.active_topic_id = clean_topic
	current_profile.practice_mode = clean_mode
	selection_changed.emit(clean_band, clean_topic, clean_mode)


func mark_topic_unlocked(band_id: String, topic_id: String) -> void:
	current_profile.mark_topic_unlocked(band_id, topic_id)


func reset_session() -> void:
	current_profile = PlayerProfile.create_default("default", "Jugador")
	is_cloud_connected = false
	if AdaptiveEngine != null and AdaptiveEngine.has_method("reset_session_metrics"):
		AdaptiveEngine.reset_session_metrics()
	session_reset.emit()
	profile_changed.emit(current_profile)
