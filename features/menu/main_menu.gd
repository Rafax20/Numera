class_name MainMenu
extends Control

## Menu principal offline-first de Numera (sin login obligatorio ni etiquetas de primaria).

const BOARD_SCENE_PATH: String = "res://features/board/board_25d.tscn"
const ALBUM_SCENE_PATH: String = "res://features/album/album_scene.tscn"
const TUTORIALS_SCENE_PATH: String = "res://features/tutorials/tutorials_scene.tscn"
const TEACHER_PANEL_SCENE_PATH: String = "res://features/teacher_panel/teacher_panel.tscn"

@onready var profile_summary: Label = $Margin/Layout/TopBar/ProfileSummary
@onready var play_button: Button = $Margin/Layout/CenterCard/Card/VBox/Buttons/PlayRow/PlayButton
@onready var party_button: Button = $Margin/Layout/CenterCard/Card/VBox/Buttons/PlayRow/PartyButton
@onready var profile_button: Button = $Margin/Layout/CenterCard/Card/VBox/Buttons/ProfileButton
@onready var settings_button: Button = $Margin/Layout/CenterCard/Card/VBox/Buttons/SettingsButton
@onready var album_button: Button = $Margin/Layout/CenterCard/Card/VBox/Buttons/AlbumButton
@onready var tutorials_button: Button = $Margin/Layout/CenterCard/Card/VBox/Buttons/SecondaryRow/TutorialsButton
@onready var teacher_button: Button = $Margin/Layout/CenterCard/Card/VBox/Buttons/SecondaryRow/TeacherButton
@onready var quit_button: Button = $Margin/Layout/CenterCard/Card/VBox/Buttons/QuitButton
@onready var status_label: Label = $Margin/Layout/CenterCard/Card/VBox/StatusLabel
@onready var fingerprint_label: Label = $Margin/Layout/BottomBar/FingerprintLabel

@onready var profile_modal: ProfileModal = $Modals/ProfileModal
@onready var settings_modal: SettingsModal = $Modals/SettingsModal
@onready var practice_modal: PracticeSelectorModal = $Modals/PracticeSelectorModal
@onready var party_modal: PartyLobbyModal = $Modals/PartyLobbyModal


func _ready() -> void:
	DisplaySettingsService.load_and_apply()
	var last_id: String = PersistenceService.load_last_profile_id()
	var profile: PlayerProfile = PersistenceService.load_profile(last_id, "Jugador")
	SessionManager.start_local_session(profile)

	if ContentRepository.get_bands().is_empty():
		ContentRepository.load_bands_catalog()
	var active_band: String = profile.active_band_id
	if ContentRepository.get_band(active_band) != null:
		ContentRepository.load_band(active_band)
		AdaptiveEngine.configure_for_band(ContentRepository.get_band(active_band))

	if quit_button != null and AppConfig.is_web_build():
		quit_button.visible = false

	_connect_signals()
	_refresh_summary()


func _connect_signals() -> void:
	if play_button != null:
		play_button.pressed.connect(_on_play_pressed)
	if party_button != null:
		party_button.pressed.connect(_on_party_pressed)
	if profile_button != null:
		profile_button.pressed.connect(_on_profile_pressed)
	if settings_button != null:
		settings_button.pressed.connect(_on_settings_pressed)
	if album_button != null:
		album_button.pressed.connect(_on_album_pressed)
	if tutorials_button != null:
		tutorials_button.pressed.connect(_on_tutorials_pressed)
	if teacher_button != null:
		teacher_button.pressed.connect(_on_teacher_pressed)
	if quit_button != null:
		quit_button.pressed.connect(_on_quit_pressed)

	if profile_modal != null:
		profile_modal.profile_selected.connect(_on_profile_selected)
	if practice_modal != null:
		practice_modal.selection_confirmed.connect(_on_selection_confirmed)
	if party_modal != null:
		party_modal.party_confirmed.connect(_on_party_confirmed)


func _refresh_summary() -> void:
	var profile: PlayerProfile = SessionManager.current_profile
	var band: BandDefinition = ContentRepository.get_band(profile.active_band_id)
	var band_text: String = band.display_name if band != null else profile.active_band_id
	if profile_summary != null:
		profile_summary.text = "Perfil: %s  |  Monedas: %d  |  %s" % [
			profile.display_name,
			profile.coins,
			band_text,
		]
	if fingerprint_label != null:
		var fp: String = ContentRepository.get_curriculum_fingerprint()
		var fp_display: String = fp if not fp.is_empty() else "sin_datos"
		fingerprint_label.text = "Modo Offline  |  Banco: %s" % fp_display


func _on_play_pressed() -> void:
	if status_label != null:
		status_label.text = ""
	if practice_modal != null:
		practice_modal.show_modal()


func _on_party_pressed() -> void:
	if status_label != null:
		status_label.text = ""
	if party_modal != null:
		party_modal.show_modal()


func _on_profile_pressed() -> void:
	if status_label != null:
		status_label.text = ""
	if profile_modal != null:
		profile_modal.show_modal()


func _on_settings_pressed() -> void:
	if status_label != null:
		status_label.text = ""
	if settings_modal != null:
		settings_modal.show_modal()


func _on_album_pressed() -> void:
	if status_label != null:
		status_label.text = ""
	SceneRouter.change_scene(ALBUM_SCENE_PATH, true)


func _on_tutorials_pressed() -> void:
	if status_label != null:
		status_label.text = ""
	SceneRouter.change_scene(TUTORIALS_SCENE_PATH, true)


func _on_teacher_pressed() -> void:
	if status_label != null:
		status_label.text = ""
	SceneRouter.change_scene(TEACHER_PANEL_SCENE_PATH, true)


func _on_quit_pressed() -> void:
	get_tree().quit()


func _on_profile_selected(_profile: PlayerProfile) -> void:
	_refresh_summary()
	if status_label != null:
		status_label.text = "Perfil activo: %s" % SessionManager.current_profile.display_name


func _on_selection_confirmed(band_id: String, topic_id: String, mode: String) -> void:
	SessionManager.clear_party_session()
	ContentRepository.load_band(band_id)
	var band: BandDefinition = ContentRepository.get_band(band_id)
	if band != null:
		AdaptiveEngine.configure_for_band(band)
	SessionManager.set_practice_selection(band_id, topic_id, mode)
	PersistenceService.save_profile(SessionManager.current_profile)
	PersistenceService.save_last_profile_id(SessionManager.current_profile.profile_id)
	_refresh_summary()
	SceneRouter.change_scene(BOARD_SCENE_PATH, true)


func _on_party_confirmed(config: Dictionary) -> void:
	SessionManager.start_party_session(config)
	SceneRouter.change_scene(BOARD_SCENE_PATH, true)
