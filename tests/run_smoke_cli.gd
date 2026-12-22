extends SceneTree

## Runner CLI de pruebas automatizadas:
## godot --headless --path . --script res://tests/run_smoke_cli.gd


func _initialize() -> void:
	var total_passed: int = 0
	var total_failed: int = 0

	var suites: Array[Dictionary] = [
		{"name": "Phase 1 Smoke", "report": TestPhase1Smoke.run_all()},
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

	for suite: Dictionary in suites:
		print("=== %s ===" % str(suite.get("name", "")))
		var rep: Dictionary = suite.get("report", {}) as Dictionary
		var details: Variant = rep.get("details", [])
		if details is Array:
			for line: Variant in (details as Array):
				print(str(line))
		total_passed += int(rep.get("passed", 0))
		total_failed += int(rep.get("failed", 0))

	print("=== TOTAL: %d PASS, %d FAIL ===" % [total_passed, total_failed])
	quit(0 if total_failed == 0 else 1)
