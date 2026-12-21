class_name BoardDefinition
extends RefCounted

## Definicion data-driven de un tablero/mundo multi-ruta.

var board_id: String = ""
var title: String = ""
var total_tiles: int = 29
var branch_tile: int = 12
var shortcut_total_tiles: int = 24
var main_path: Array[Dictionary] = []
var shortcut_path: Array[Dictionary] = []
var fallback_rules: Dictionary = {}


static func from_dict(data: Dictionary) -> BoardDefinition:
	var board := BoardDefinition.new()
	board.board_id = str(data.get("board_id", "")).strip_edges()
	board.title = str(data.get("title", board.board_id)).strip_edges()
	board.total_tiles = int(data.get("total_tiles", 29))
	board.branch_tile = int(data.get("branch_tile", 12))
	board.shortcut_total_tiles = int(data.get("shortcut_total_tiles", 24))
	var raw_main: Variant = data.get("main_path", [])
	if raw_main is Array:
		for item in raw_main:
			if item is Dictionary:
				board.main_path.append((item as Dictionary).duplicate(true))
	var raw_short: Variant = data.get("shortcut_path", [])
	if raw_short is Array:
		for item in raw_short:
			if item is Dictionary:
				board.shortcut_path.append((item as Dictionary).duplicate(true))
	var raw_rules: Variant = data.get("fallback_rules", {})
	if raw_rules is Dictionary:
		board.fallback_rules = (raw_rules as Dictionary).duplicate(true)
	return board


func get_max_tile(use_shortcut: bool) -> int:
	return shortcut_total_tiles if use_shortcut else total_tiles


func get_tile(index: int, use_shortcut: bool) -> Dictionary:
	var active_path: Array[Dictionary] = shortcut_path if (use_shortcut and index >= branch_tile) else main_path
	for tile in active_path:
		if int(tile.get("index", -1)) == index:
			return tile
	return {}
