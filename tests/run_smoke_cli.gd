extends SceneTree

## Runner CLI opcional: godot --headless --script res://tests/run_smoke_cli.gd


func _initialize() -> void:
	var report := TestPhase1Smoke.run_all()
	var details: Array = report.get("details", [])
	for line in details:
		print(str(line))
	var passed := int(report.get("passed", 0))
	var failed := int(report.get("failed", 0))
	print("Resultado Phase 1 Smoke: %d PASS, %d FAIL" % [passed, failed])
	quit(0 if failed == 0 else 1)
