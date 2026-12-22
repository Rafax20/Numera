extends Control

## Escena temporal de verificacion de Fase 1 (nucleo offline, autoloads y carga asincrona).

@onready var autoloads_label: RichTextLabel = $Margin/Card/VBox/AutoloadsStatus
@onready var test_output: RichTextLabel = $Margin/Card/VBox/TestOutput
@onready var run_tests_btn: Button = $Margin/Card/VBox/ButtonsRow/RunTestsButton
@onready var load_screen_btn: Button = $Margin/Card/VBox/ButtonsRow/TestLoadingButton
@onready var volume_slider: HSlider = $Margin/Card/VBox/VolumeRow/MasterSlider
@onready var volume_value_label: Label = $Margin/Card/VBox/VolumeRow/VolumeValue


func _ready() -> void:
	_refresh_autoload_status()
	if run_tests_btn != null:
		run_tests_btn.pressed.connect(_on_run_tests_pressed)
	if load_screen_btn != null:
		load_screen_btn.pressed.connect(_on_test_loading_pressed)
	if volume_slider != null:
		var current_vol := AudioManager.get_bus_volume("Master")
		volume_slider.value = current_vol
		_update_volume_label(current_vol)
		volume_slider.value_changed.connect(_on_volume_changed)


func _refresh_autoload_status() -> void:
	if autoloads_label == null:
		return
	var entries: Array[String] = [
		"AppConfig: OK (offline_only=" + str(AppConfig.offline_only) + ")",
		"SessionManager: OK (perfil=" + SessionManager.current_profile.display_name + ")",
		"ContentRepository: OK (bandas=" + str(ContentRepository.get_bands().size()) + ")",
		"AdaptiveEngine: OK (fast=" + str(AdaptiveEngine.fast_threshold_sec) + "s, slow=" + str(AdaptiveEngine.slow_threshold_sec) + "s)",
		"PersistenceService: OK (dir=" + PersistenceService.SAVES_DIR + ")",
		"AudioManager: OK (buses=" + str(AudioServer.bus_count) + ")",
		"SceneRouter: OK (loading_screen lista)",
	]
	autoloads_label.text = "\n".join(entries)


func _on_run_tests_pressed() -> void:
	var suites: Array[Dictionary] = [
		{"name": "Phase 1 Smoke", "report": TestPhase1Smoke.run_all(AudioManager, PersistenceService)},
		{"name": "Phase 2 ContentRepository", "report": TestContentRepository.run_all()},
		{"name": "Phase 2 AdaptiveEngine", "report": TestAdaptiveEngine.run_all()},
		{"name": "Phase 3 Menu", "report": TestPhase3Menu.run_all()},
		{"name": "Phase 4 Board", "report": TestPhase4Board.run_all()},
		{"name": "Phase 5 Minigames", "report": TestPhase5Minigames.run_all()},
		{"name": "Phase 6 Metagame", "report": TestPhase6Metagame.run_all()},
		{"name": "Phase 7 Pedagogy", "report": TestPhase7Pedagogy.run_all()},
		{"name": "Phase 8 E2E", "report": TestPhase8E2E.run_all()},
		{"name": "Phase 8B Party", "report": TestPhase8BParty.run_all()},
		{"name": "Phase 9 Steam", "report": TestPhase9Steam.run_all()},
	]
	var lines: Array[String] = []
	var total_passed: int = 0
	var total_failed: int = 0
	for suite: Dictionary in suites:
		lines.append("=== " + str(suite.get("name", "")) + " ===")
		var report: Dictionary = suite.get("report", {}) as Dictionary
		var details: Variant = report.get("details", [])
		if details is Array:
			for item: Variant in (details as Array):
				lines.append(str(item))
		total_passed += int(report.get("passed", 0))
		total_failed += int(report.get("failed", 0))
	lines.append("")
	lines.append("Resumen total: %d PASS, %d FAIL" % [total_passed, total_failed])
	if test_output != null:
		test_output.text = "\n".join(lines)


func _on_test_loading_pressed() -> void:
	SceneRouter.change_scene("res://features/menu/boot_smoke.tscn", true, false)


func _on_volume_changed(new_value: float) -> void:
	AudioManager.set_bus_volume("Master", new_value, true)
	_update_volume_label(new_value)


func _update_volume_label(value: float) -> void:
	if volume_value_label != null:
		volume_value_label.text = "%d%%" % int(round(value * 100.0))
