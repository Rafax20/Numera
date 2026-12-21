extends Node

## Autoload 7/7: Enrutamiento centralizado de escenas con carga asincrona y pila de retorno.

signal scene_change_requested(target_path: String)

const LOADING_SCENE_PATH: String = "res://ui/components/loading_screen.tscn"
const DEFAULT_FALLBACK_SCENE: String = "res://features/menu/boot_smoke.tscn"

var _target_scene_path: String = ""
var _load_progress: Array = []
var _history: Array[String] = []
var _load_started: bool = false


func change_scene(target_path: String, use_loading_screen: bool = true, record_history: bool = true) -> void:
	if target_path.is_empty() or not ResourceLoader.exists(target_path):
		push_error("SceneRouter: Escena invalida o inexistente: %s" % target_path)
		return

	var current := get_tree().current_scene
	if record_history and current != null and not current.scene_file_path.is_empty():
		var current_path := current.scene_file_path
		if current_path != LOADING_SCENE_PATH and current_path != target_path:
			_history.append(current_path)

	_target_scene_path = target_path
	_load_started = false
	scene_change_requested.emit(target_path)

	if use_loading_screen and ResourceLoader.exists(LOADING_SCENE_PATH):
		var err := ResourceLoader.load_threaded_request(target_path)
		if err == OK:
			_load_started = true
			get_tree().change_scene_to_file(LOADING_SCENE_PATH)
			return

	get_tree().change_scene_to_file(target_path)


func go_back(fallback_path: String = DEFAULT_FALLBACK_SCENE, use_loading_screen: bool = true) -> void:
	if _history.is_empty():
		change_scene(fallback_path, use_loading_screen, false)
		return
	var previous_path: String = _history.pop_back()
	change_scene(previous_path, use_loading_screen, false)


func get_target_scene() -> String:
	return _target_scene_path


func get_load_progress() -> float:
	if not _load_started or _target_scene_path.is_empty():
		return 0.0
	var _status := ResourceLoader.load_threaded_get_status(_target_scene_path, _load_progress)
	if not _load_progress.is_empty():
		return clampf(float(_load_progress[0]), 0.0, 1.0)
	return 0.0


func is_target_loaded() -> bool:
	if not _load_started or _target_scene_path.is_empty():
		return false
	return ResourceLoader.load_threaded_get_status(_target_scene_path) == ResourceLoader.THREAD_LOAD_LOADED


func has_load_failed() -> bool:
	if not _load_started or _target_scene_path.is_empty():
		return true
	var status := ResourceLoader.load_threaded_get_status(_target_scene_path)
	return status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE


func commit_loaded_scene() -> void:
	if not _load_started or _target_scene_path.is_empty():
		return
	var packed := ResourceLoader.load_threaded_get(_target_scene_path) as PackedScene
	_load_started = false
	if packed == null:
		push_error("SceneRouter: No se pudo obtener PackedScene para %s" % _target_scene_path)
		return
	get_tree().change_scene_to_packed(packed)


func clear_history() -> void:
	_history.clear()
