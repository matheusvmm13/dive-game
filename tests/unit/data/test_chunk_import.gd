extends GutTest

## The prototype importer (docs/proposals/level-authoring.md): a Sprite Fusion map.json becomes a
## ChunkDef in the existing format, or a plain-language error. Nothing here touches the game.

const FIXTURE := "res://tests/fixtures/sprite_fusion/B_FORK_03.map.json"
const SHEET := "res://assets/sprites/tilesets/tileset_trench_512x512.png"
const CHUNK_DIR := "res://assets/data/chunks/"

var _by_symbol: Dictionary = {}
var _by_key: Dictionary = {}
var _document: Dictionary = {}


func before_all() -> void:
	_document = JSON.parse_string(FileAccess.get_file_as_string(ChunkImport.INDEX_PATH))
	for tile: Dictionary in _document["tiles"]:
		_by_key[tile["key"]] = tile
		var symbol := str(tile["chunk_symbol"])
		if not symbol.is_empty() and not _by_symbol.has(symbol):
			_by_symbol[symbol] = tile


func _tile(symbol: String, column: int, row: int) -> Dictionary:
	return {"id": str(int(_by_symbol[symbol]["id"])), "x": column, "y": row}


func _map(tiles: Array, tile_size: int = 64, layer_name: String = "path") -> String:
	return JSON.stringify({"tileSize": tile_size, "mapWidth": 3, "mapHeight": 4,
		"layers": [{"name": layer_name, "tiles": tiles, "collider": false}]})


func _map_for_parts(parts: PackedStringArray) -> String:
	var tiles: Array = []
	var row := 0
	for part in parts:
		if part.contains("|"):
			var lanes := part.split("|")
			for index in lanes[0].length():
				tiles.append(_tile(lanes[0][index], ChunkImport.LEFT, row + index))
				tiles.append(_tile(lanes[1][index], ChunkImport.RIGHT, row + index))
			row += lanes[0].length()
		else:
			for index in part.length():
				tiles.append(_tile(part[index], ChunkImport.CENTER, row + index))
			row += part.length()
	return _map(tiles)


func _import(text: String, chunk_id: String = "B_OBS_09") -> ChunkImport.Result:
	return ChunkImport.import_text(text, ChunkImport.meta_from_id(chunk_id))


func _errors(text: String, chunk_id: String = "B_OBS_09") -> String:
	var result := _import(text, chunk_id)
	assert_false(result.ok(), "expected a rejected map")
	return "\n".join(result.errors)


func test_fixture_map_becomes_a_fork_chunk() -> void:
	var meta := ChunkImport.meta_from_id("B_FORK_03")
	meta["title"] = "Test Split"
	var result := ChunkImport.import_file(FIXTURE, meta)
	assert_true(result.ok(), "\n".join(result.errors))
	assert_eq(result.chunk.id, &"B_FORK_03")
	assert_eq(result.chunk.zone, &"b")
	assert_eq(result.chunk.tag, &"fork")
	assert_eq(result.chunk.height, 3)
	assert_eq(result.chunk.parts, PackedStringArray([".", "1c|c2"]))
	assert_eq(result.warnings.size(), 0)


func test_imported_chunk_builds_the_trench_the_map_shows() -> void:
	var meta := ChunkImport.meta_from_id("B_FORK_03")
	var result := ChunkImport.import_file(FIXTURE, meta)
	var info := GameContent.ChunkInfo.new()
	info.id = result.chunk.id
	info.title = result.chunk.title
	info.zone = result.chunk.zone
	info.tag = result.chunk.tag
	info.height = result.chunk.height
	info.parts = result.chunk.parts
	var template := ChunkTemplate.from_info(info)
	assert_true(template.is_valid())
	assert_true(template.is_fork())
	var graph := TrenchGraph.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	template.build_into(graph, rng)
	assert_eq(graph.length(), 3, "a fork counts one lane's length")


func test_every_shipped_chunk_survives_a_drawn_round_trip() -> void:
	var content := ContentFactory.real()
	assert_eq(content.chunks.size(), 12)
	for chunk_id in content.chunks:
		var info: GameContent.ChunkInfo = content.chunks[chunk_id]
		var meta := {"id": String(info.id), "title": info.title, "zone": info.zone, "tag": info.tag}
		var result := ChunkImport.import_text(_map_for_parts(info.parts), meta)
		assert_true(result.ok(), "%s: %s" % [chunk_id, "\n".join(result.errors)])
		if result.ok():
			assert_eq(result.chunk.parts, info.parts, "%s parts" % chunk_id)
			assert_eq(result.chunk.height, info.height, "%s height" % chunk_id)
			var shipped := FileAccess.get_file_as_string("%s%s.tres" % [CHUNK_DIR, chunk_id])
			assert_eq(ChunkImport.to_tres(result.chunk), shipped, "%s .tres text" % chunk_id)


func test_meta_from_id_reads_zone_and_tag() -> void:
	var meta := ChunkImport.meta_from_id("C_LITE_03")
	assert_eq(meta["zone"], &"c")
	assert_eq(meta["tag"], &"risk_lite")
	assert_eq(ChunkImport.meta_from_id("B_OBS_01")["tag"], &"obstacle")
	assert_eq(ChunkImport.meta_from_id("oops")["zone"], &"")


func test_wrong_tile_size_says_what_to_set() -> void:
	assert_string_contains(_errors(_map([_tile(".", 1, 0), _tile(".", 1, 1), _tile(".", 1, 2)], 16)), "set the project tile size to 64")


func test_missing_path_layer_lists_the_layers() -> void:
	var text := _map([_tile(".", 1, 0)], 64, "decor")
	assert_string_contains(_errors(text), "No layer named \"path\" (layers found: decor)")


func test_layer_name_is_not_case_sensitive() -> void:
	var tiles := [_tile(".", 1, 0), _tile("2", 1, 1), _tile("c", 1, 2)]
	assert_true(_import(_map(tiles, 64, "Path")).ok())


func test_hazard_tiles_are_rejected_with_the_reason() -> void:
	var snag: Dictionary = _by_key["cable_snag"]
	var tiles := [_tile(".", 1, 0), {"id": str(int(snag["id"])), "x": 1, "y": 1}, _tile(".", 1, 2)]
	var message := _errors(_map(tiles))
	assert_string_contains(message, "cable_snag")
	assert_string_contains(message, "DECISIONS 0007")


func test_unknown_tile_id_is_rejected() -> void:
	var tiles := [_tile(".", 1, 0), {"id": "63", "x": 1, "y": 1}, _tile(".", 1, 2)]
	assert_string_contains(_errors(_map(tiles)), "Unknown tile id \"63\"")


func test_a_gap_row_is_rejected() -> void:
	var tiles := [_tile(".", 1, 0), _tile(".", 1, 2), _tile("1", 1, 3)]
	assert_string_contains(_errors(_map(tiles)), "Row 1: empty")


func test_half_a_fork_and_a_mixed_row_are_rejected() -> void:
	var half := [_tile(".", 1, 0), _tile(".", 0, 1), _tile(".", 1, 2)]
	assert_string_contains(_errors(_map(half)), "needs both lanes")
	var mixed := [_tile(".", 1, 0), _tile(".", 1, 1), _tile(".", 0, 1), _tile(".", 1, 2)]
	assert_string_contains(_errors(_map(mixed)), "cannot share a row")


func test_tiles_outside_the_three_lanes_are_rejected() -> void:
	var tiles := [_tile(".", 1, 0), _tile(".", 3, 1), _tile(".", 1, 2)]
	assert_string_contains(_errors(_map(tiles)), "outside the chunk")


func test_two_tiles_on_one_cell_are_rejected() -> void:
	var tiles := [_tile(".", 1, 0), _tile("1", 1, 0), _tile(".", 1, 1), _tile(".", 1, 2)]
	assert_string_contains(_errors(_map(tiles)), "Two tiles on column 1, row 0")


func test_an_empty_path_layer_is_rejected() -> void:
	assert_string_contains(_errors(_map([])), "has no tiles")


func test_height_must_match_the_zone() -> void:
	var tall := [_tile(".", 1, 0), _tile(".", 1, 1), _tile(".", 1, 2), _tile(".", 1, 3)]
	assert_string_contains(_errors(_map(tall), "B_OBS_09"), "zone B obstacle chunks are 3")
	assert_true(_import(_map(tall), "A_ENTRY_09").ok(), "zone A chunks are four rows tall")


func test_a_fork_needs_the_fork_tag_and_the_fork_tag_needs_a_fork() -> void:
	var fork_rows := [_tile(".", 0, 0), _tile(".", 2, 0), _tile("1", 0, 1), _tile("2", 2, 1), _tile("c", 0, 2), _tile("c", 2, 2)]
	assert_string_contains(_errors(_map(fork_rows), "B_OBS_09"), "Only zone B fork chunks")
	assert_true(_import(_map(fork_rows), "B_FORK_09").ok())
	var plain := [_tile(".", 1, 0), _tile("1", 1, 1), _tile("c", 1, 2)]
	assert_string_contains(_errors(_map(plain), "B_FORK_09"), "needs at least one fork row")


func test_a_tag_from_another_zone_is_rejected() -> void:
	var plain := [_tile(".", 1, 0), _tile("1", 1, 1)]
	assert_string_contains(_errors(_map(plain), "D_FORK_01"), "does not belong to zone D")


func test_not_json_and_missing_id_are_rejected() -> void:
	assert_string_contains(_errors("this is not json"), "not a JSON object")
	var result := ChunkImport.import_text(_map([_tile(".", 1, 0), _tile(".", 1, 1), _tile(".", 1, 2)]), {})
	assert_false(result.ok())
	assert_string_contains("\n".join(result.errors), "A chunk id is required")


func test_a_loose_id_imports_with_a_warning() -> void:
	var meta := {"id": "B_OBS_9", "zone": &"b", "tag": &"obstacle"}
	var result := ChunkImport.import_text(_map([_tile(".", 1, 0), _tile("1", 1, 1), _tile("c", 1, 2)]), meta)
	assert_true(result.ok())
	assert_eq(result.warnings.size(), 1)


func test_tile_index_matches_the_sheet_and_the_core_symbols() -> void:
	var image := Image.load_from_file(ProjectSettings.globalize_path(SHEET))
	assert_not_null(image)
	var tile_size := int(_document["tile_size"])
	assert_eq(image.get_width(), int(_document["width"]))
	assert_eq(image.get_height(), int(_document["height"]))
	assert_eq(image.get_width() % tile_size, 0)
	assert_eq(image.get_height() % tile_size, 0)
	var cells := int(_document["columns"]) * int(_document["rows"])
	var seen := {}
	for tile: Dictionary in _document["tiles"]:
		var id := int(tile["id"])
		assert_true(id >= 0 and id < cells, "id %d is on the sheet" % id)
		assert_false(seen.has(id), "id %d is used once" % id)
		seen[id] = true
		assert_eq(id, int(tile["row"]) * int(_document["columns"]) + int(tile["column"]))
		var symbol := str(tile["chunk_symbol"])
		if bool(tile["authorable_in_chunk"]):
			assert_true(ChunkTemplate.is_symbol(symbol), "%s is a chunk symbol" % tile["key"])
		else:
			assert_eq(symbol, "")
	for symbol in ChunkTemplate.SYMBOLS:
		assert_true(_by_symbol.has(symbol), "symbol %s has a tile to draw it with" % symbol)
