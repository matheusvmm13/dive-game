class_name SaveStore
extends RefCounted

## JSON files under a directory the caller picks. Tests pass a temp folder.
## The game passes `user://`. Nothing here chooses the real profile path.
##
## A write lands in `<name>.json.tmp`, then `DirAccess.rename_absolute` moves it
## onto `<name>.json`. Godot 4.7 replaces an existing file. On failure the
## previous file stays and the temp file is removed.

const VERSION := 1


var root: String = ""


func _init(directory: String) -> void:
	root = directory
	DirAccess.make_dir_recursive_absolute(root)


func path_for(name: String) -> String:
	return root.path_join("%s.json" % name)


func exists(name: String) -> bool:
	return FileAccess.file_exists(path_for(name))


func write_document(name: String, data: Dictionary) -> bool:
	var text := JSON.stringify(data, "\t")
	if text.is_empty():
		return false
	var target := path_for(name)
	var tmp := target + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.close()
	if not FileAccess.file_exists(tmp):
		return false
	var err := DirAccess.rename_absolute(tmp, target)
	if err != OK:
		if FileAccess.file_exists(tmp):
			DirAccess.remove_absolute(tmp)
		return false
	return true


## `{ok, data, error}`. `error` is `missing`, `corrupt` or `newer`.
## A corrupt file is renamed to `<name>.json.corrupt` and is not returned as data.
## A newer version is left in place and not overwritten by the caller of this read.
func read_document(name: String) -> Dictionary:
	var path := path_for(name)
	if not FileAccess.file_exists(path):
		return {"ok": false, "data": {}, "error": "missing"}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY or not _version_ok(parsed):
		_mark_corrupt(name)
		return {"ok": false, "data": {}, "error": "corrupt"}
	var version := int(parsed["version"])
	if version > VERSION:
		return {"ok": false, "data": {}, "error": "newer"}
	if version < 1:
		_mark_corrupt(name)
		return {"ok": false, "data": {}, "error": "corrupt"}
	return {"ok": true, "data": parsed, "error": ""}


func remove_document(name: String) -> void:
	var path := path_for(name)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


## Parse error, missing field or wrong type. The file is kept as `<name>.json.corrupt`.
func quarantine(name: String) -> void:
	_mark_corrupt(name)


func quarantined(name: String) -> bool:
	return FileAccess.file_exists(path_for(name) + ".corrupt")


func _version_ok(data: Dictionary) -> bool:
	if not data.has("version"):
		return false
	var value: Variant = data["version"]
	return typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT


func _mark_corrupt(name: String) -> void:
	var path := path_for(name)
	var broken := path + ".corrupt"
	if FileAccess.file_exists(broken):
		DirAccess.remove_absolute(broken)
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(path, broken)
