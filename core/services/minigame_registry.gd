class_name MinigameRegistry
extends RefCounted

## Registro central y fabrica de los 7 minijuegos oficiales de Numera.

const REGISTRY: Dictionary = {
	"arcade_targets": {
		"scene_path": "res://features/minigames/arcade_targets/arcade_targets.tscn",
		"title": "Objetivos del Valle",
		"question_count": 5,
		"target_hits": 3,
		"max_lives": 3,
		"preferred_topic": "",
	},
	"balance_scale": {
		"scene_path": "res://features/minigames/balance_scale/balance_scale.tscn",
		"title": "Balanza Prehistorica",
		"question_count": 5,
		"target_hits": 3,
		"max_lives": 3,
		"preferred_topic": "",
	},
	"circuit_match": {
		"scene_path": "res://features/minigames/circuit_match/circuit_match.tscn",
		"title": "Conecta los Fosiles",
		"question_count": 4,
		"target_hits": 4,
		"max_lives": 3,
		"preferred_topic": "",
	},
	"conveyor_sort": {
		"scene_path": "res://features/minigames/conveyor_sort/conveyor_sort.tscn",
		"title": "Cinta Clasificadora",
		"question_count": 6,
		"target_hits": 4,
		"max_lives": 3,
		"preferred_topic": "",
	},
	"explorer_hunt": {
		"scene_path": "res://features/minigames/explorer_hunt/explorer_hunt.tscn",
		"title": "Expedicion por Etapas",
		"question_count": 5,
		"target_hits": 3,
		"max_lives": 3,
		"preferred_topic": "",
	},
	"lab_builder": {
		"scene_path": "res://features/minigames/lab_builder/lab_builder.tscn",
		"title": "Laboratorio de Proporciones",
		"question_count": 4,
		"target_hits": 2,
		"max_lives": 3,
		"preferred_topic": "regla_de_tres",
	},
	"cockpit_choice": {
		"scene_path": "res://features/minigames/cockpit_choice/cockpit_choice.tscn",
		"title": "Compuertas del Atajo",
		"question_count": 3,
		"target_hits": 2,
		"max_lives": 2,
		"preferred_topic": "",
	},
}


static func list_ids() -> Array[String]:
	var ids: Array[String] = []
	for k: Variant in REGISTRY.keys():
		ids.append(str(k))
	return ids


static func has_minigame(minigame_id: String) -> bool:
	return REGISTRY.has(minigame_id.strip_edges())


static func get_scene_path(minigame_id: String) -> String:
	var cfg: Dictionary = get_config(minigame_id)
	return str(cfg.get("scene_path", ""))


static func get_config(minigame_id: String) -> Dictionary:
	var key: String = minigame_id.strip_edges()
	if not REGISTRY.has(key):
		return {}
	return (REGISTRY[key] as Dictionary).duplicate(true)


static func instantiate_minigame(minigame_id: String) -> MinigameBase:
	var scene_path: String = get_scene_path(minigame_id)
	if scene_path.is_empty():
		return null
	var packed: PackedScene = load(scene_path) as PackedScene
	if packed == null:
		push_warning("MinigameRegistry: no se pudo cargar %s" % scene_path)
		return null
	var inst: Node = packed.instantiate()
	if inst is MinigameBase:
		return inst as MinigameBase
	if inst != null:
		inst.free()
	push_warning("MinigameRegistry: %s no hereda de MinigameBase" % scene_path)
	return null
