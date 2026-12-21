class_name JsonStorageService
extends RefCounted

## Utilidades puras de persistencia JSON atomica, respaldo .bak y union monotonica.


static func merge_unique_ints(list_a: Array, list_b: Array) -> Array[int]:
	var merged: Array[int] = []
	for item in list_a:
		if item == null:
			continue
		var val := int(item)
		if not merged.has(val):
			merged.append(val)
	for item in list_b:
		if item == null:
			continue
		var val := int(item)
		if not merged.has(val):
			merged.append(val)
	merged.sort()
	return merged


static func ensure_parent_dir(file_path: String) -> Error:
	var dir_path := file_path.get_base_dir()
	if dir_path.is_empty():
		return OK
	return DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir_path))


static func save_json_atomic(file_path: String, payload: Dictionary) -> Error:
	var dir_err := ensure_parent_dir(file_path)
	if dir_err != OK:
		return dir_err

	var tmp_path := file_path + ".tmp"
	var bak_path := file_path + ".bak"
	var json_text := JSON.stringify(payload, "\t")

	var tmp_file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if tmp_file == null:
		return FileAccess.get_open_error()
	tmp_file.store_string(json_text)
	tmp_file.flush()
	tmp_file.close()

	var abs_target := ProjectSettings.globalize_path(file_path)
	var abs_tmp := ProjectSettings.globalize_path(tmp_path)
	var abs_bak := ProjectSettings.globalize_path(bak_path)

	if FileAccess.file_exists(file_path):
		if FileAccess.file_exists(bak_path):
			DirAccess.remove_absolute(abs_bak)
		var rotate_err := DirAccess.rename_absolute(abs_target, abs_bak)
		if rotate_err != OK:
			var prev_text := FileAccess.get_file_as_string(file_path)
			var bak_file := FileAccess.open(bak_path, FileAccess.WRITE)
			if bak_file != null:
				bak_file.store_string(prev_text)
				bak_file.close()
			DirAccess.remove_absolute(abs_target)

	var rename_err := DirAccess.rename_absolute(abs_tmp, abs_target)
	if rename_err != OK:
		push_error("JsonStorageService: No se pudo renombrar %s a %s (err=%d)" % [tmp_path, file_path, rename_err])
	return rename_err


static func load_json_with_fallback(file_path: String) -> Dictionary:
	var primary: Variant = load_json_variant(file_path)
	if primary is Dictionary:
		return primary as Dictionary
	var backup: Variant = load_json_variant(file_path + ".bak")
	if backup is Dictionary:
		return backup as Dictionary
	return {}


static func load_json_variant(file_path: String) -> Variant:
	if not FileAccess.file_exists(file_path):
		return null
	var file := FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		return null
	var text := file.get_as_text()
	file.close()
	var parser := JSON.new()
	if parser.parse(text) != OK:
		push_warning("JsonStorageService: JSON invalido en %s (linea %d): %s" % [file_path, parser.get_error_line(), parser.get_error_message()])
		return null
	return parser.data
