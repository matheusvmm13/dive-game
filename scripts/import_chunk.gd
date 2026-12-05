extends SceneTree

## Checks a Sprite Fusion export and prints the chunk it makes (prototype, docs/proposals/level-authoring.md).
## It never touches the game: it reads the map, prints the errors or the `.tres` text, and with --out writes that text.
## Run: GODOT_MCP_RUNTIME=0 godot --headless -s scripts/import_chunk.gd -- path/to/map.json --id=B_FORK_03 [--title="Greedy Fork"] [--zone=b] [--tag=fork] [--out=assets/data/chunks/B_FORK_03.tres]
## Exit code 0 when the chunk is valid, 1 when it is not, 2 on a usage error.


func _initialize() -> void:
	var path := ""
	var options := {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--"):
			var pair := arg.trim_prefix("--").split("=", true, 1)
			options[pair[0]] = pair[1] if pair.size() > 1 else ""
		elif path.is_empty():
			path = arg
	if path.is_empty() or str(options.get("id", "")).is_empty():
		printerr("usage: godot --headless -s scripts/import_chunk.gd -- <map.json> --id=B_FORK_03 [--title=..] [--zone=b] [--tag=fork] [--out=<file.tres>]")
		quit(2)
		return
	var meta := ChunkImport.meta_from_id(str(options["id"]))
	for key in ["title", "zone", "tag"]:
		if options.has(key):
			meta[key] = options[key]
	var result := ChunkImport.import_file(path, meta)
	for warning in result.warnings:
		print("warning: %s" % warning)
	for error in result.errors:
		printerr("error: %s" % error)
	if not result.ok():
		quit(1)
		return
	var text := ChunkImport.to_tres(result.chunk)
	print("ok: %s, zone %s, tag %s, %d rows, parts %s" % [result.chunk.id, result.chunk.zone, result.chunk.tag, result.chunk.height, result.chunk.parts])
	var out := str(options.get("out", ""))
	if out.is_empty():
		print(text)
	else:
		var file := FileAccess.open(out, FileAccess.WRITE)
		if file == null:
			printerr("error: cannot write %s" % out)
			quit(1)
			return
		file.store_string(text)
		print("wrote %s (add it to assets/data/catalog.tres to put it in the pool)" % out)
	quit(0)
