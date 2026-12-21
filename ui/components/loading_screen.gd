extends Control

## Pantalla de carga asincrona reutilizable gestionada por SceneRouter.

const MIN_DISPLAY_SEC: float = 0.25

@onready var progress_bar: ProgressBar = $CenterContainer/Card/VBox/ProgressBar
@onready var status_label: Label = $CenterContainer/Card/VBox/StatusLabel
@onready var detail_label: Label = $CenterContainer/Card/VBox/DetailLabel

var _elapsed: float = 0.0
var _committed: bool = false


func _ready() -> void:
	if status_label != null:
		status_label.text = "Cargando Numera..."
	if detail_label != null:
		detail_label.text = SceneRouter.get_target_scene().get_file()
	if progress_bar != null:
		progress_bar.value = 0.0


func _process(delta: float) -> void:
	if _committed:
		return

	_elapsed += delta
	var progress := SceneRouter.get_load_progress()
	if progress_bar != null:
		progress_bar.value = maxf(progress_bar.value, progress * 100.0)

	if SceneRouter.is_target_loaded() and _elapsed >= MIN_DISPLAY_SEC:
		_committed = true
		if progress_bar != null:
			progress_bar.value = 100.0
		SceneRouter.commit_loaded_scene()
		return

	if SceneRouter.has_load_failed():
		_committed = true
		if status_label != null:
			status_label.text = "No se pudo cargar la escena solicitada."
		if detail_label != null:
			detail_label.text = "Regresando a la pantalla segura..."
		await get_tree().create_timer(1.2).timeout
		SceneRouter.change_scene(SceneRouter.DEFAULT_FALLBACK_SCENE, false, false)
