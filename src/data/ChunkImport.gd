class_name ChunkImport
extends RefCounted

## Prototype importer (docs/proposals/level-authoring.md): turns a Sprite Fusion JSON export
## (`map.json`, drawn on assets/sprites/tilesets/tileset_trench_512x512.png) into a `ChunkDef`
## in the existing chunk format, and checks it against the same rules the generator relies on.
## It is not wired into the game: nothing calls it but the CLI (`scripts/import_chunk.gd`) and tests.
##
## Map convention (3 columns wide, as tall as the zone's chunks):
##  - layer `path` is the only layer read; other layers (notes, decor) are ignored.
##  - column 1 (center) holds one tile in a plain row; columns 0 and 2 (left and right lane) hold
##    one tile each in a fork row. Row 0 is the top, the shallowest tile.
##  - tile ids come from the index written by scripts/art/pack_tileset.py.
##  - only the symbols of ChunkTemplate.SYMBOLS can be drawn. Stratum hazards, Lost Loot and
##    revealed relics are rejected: the generator places them (DECISIONS 0005 and 0007).

const INDEX_PATH := "res://assets/sprites/tilesets/tileset_trench_index.json"
const PATH_LAYER := "path"
const LEFT := 0
const CENTER := 1
const RIGHT := 2

const ZONES := {&"a": ChunkTemplate.Zone.A, &"b": ChunkTemplate.Zone.B, &"c": ChunkTemplate.Zone.C, &"d": ChunkTemplate.Zone.D}
const ZONE_TAGS := {
	&"a": [&"entry"],
	&"b": [&"fork", &"obstacle"],
	&"c": [&"risk", &"risk_lite"],
	&"d": [&"jackpot"],
}
## The middle word of a chunk id (B_FORK_03) and the tag it means.
const TAG_WORDS := {
	"ENTRY": &"entry",
	"FORK": &"fork",
	"OBS": &"obstacle",
	"RISK": &"risk",
	"LITE": &"risk_lite",
	"JACKPOT": &"jackpot",
}

static var _index: Dictionary = {}


class Result:
	extends RefCounted

	var chunk: ChunkDef = null
	var errors: PackedStringArray = PackedStringArray()
	var warnings: PackedStringArray = PackedStringArray()

	func ok() -> bool:
		return chunk != null and errors.is_empty()


## id, zone and tag from a chunk id such as "B_FORK_03". Missing pieces stay empty.
static func meta_from_id(chunk_id: String) -> Dictionary:
	var words := chunk_id.split("_")
	var meta := {"id": chunk_id, "title": chunk_id, "zone": &"", "tag": &""}
	if words.size() == 3 and words[0].length() == 1 and ZONES.has(StringName(words[0].to_lower())):
		meta["zone"] = StringName(words[0].to_lower())
	if words.size() == 3 and TAG_WORDS.has(words[1]):
		meta["tag"] = TAG_WORDS[words[1]]
	return meta


## Reads `path` (a map.json) and imports it. `meta` has id (required), title, zone and tag;
## zone and tag default to what the id says.
static func import_file(path: String, meta: Dictionary) -> Result:
	if not FileAccess.file_exists(path):
		var missing := Result.new()
		missing.errors.append("File not found: %s" % path)
		return missing
	return import_text(FileAccess.get_file_as_string(path), meta)


static func import_text(json_text: String, meta: Dictionary) -> Result:
	var result := Result.new()
	var index := _load_index()
	if index.is_empty():
		result.errors.append("Tile index missing or unreadable: %s (run scripts/art/pack_tileset.py)." % INDEX_PATH)
		return result
	var json := JSON.new()
	if json.parse(json_text) != OK or not json.data is Dictionary:
		result.errors.append("Not a Sprite Fusion JSON export: the file is not a JSON object.")
		return result
	var map: Dictionary = json.data
	_check_tile_size(map, index, result)
	var cells := _read_cells(map, index, result)
	var parts := PackedStringArray()
	var height := 0
	if cells.is_empty() and result.errors.is_empty():
		result.errors.append("The \"%s\" layer has no tiles." % PATH_LAYER)
	if not cells.is_empty() and result.errors.is_empty():
		height = _row_count(cells)
		parts = _parts_from_cells(cells, height, result)
	var def := _build_def(meta, parts, height, result)
	if result.errors.is_empty():
		result.chunk = def
	return result


## The text of a `.tres` file in the format of assets/data/chunks/*.tres.
static func to_tres(def: ChunkDef) -> String:
	var quoted: PackedStringArray = PackedStringArray()
	for part in def.parts:
		quoted.append('"%s"' % part)
	var lines := PackedStringArray([
		'[gd_resource type="Resource" script_class="ChunkDef" format=3]',
		"",
		'[ext_resource type="Script" path="res://src/data/ChunkDef.gd" id="1"]',
		"",
		"[resource]",
		'script = ExtResource("1")',
		'id = &"%s"' % def.id,
		'title = "%s"' % def.title,
		'zone = &"%s"' % def.zone,
		'tag = &"%s"' % def.tag,
		"height = %d" % def.height,
		"parts = PackedStringArray(%s)" % ", ".join(quoted),
		"",
	])
	return "\n".join(lines)


static func _load_index() -> Dictionary:
	if _index.is_empty() and FileAccess.file_exists(INDEX_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(INDEX_PATH))
		if parsed is Dictionary:
			var document: Dictionary = parsed
			var by_id := {}
			for tile: Dictionary in document.get("tiles", []):
				by_id[int(tile["id"])] = tile
			_index = {"tile_size": int(document["tile_size"]), "tiles": by_id, "kinds": document.get("kinds", {})}
	return _index


static func _check_tile_size(map: Dictionary, index: Dictionary, result: Result) -> void:
	var size := int(map.get("tileSize", -1))
	if size != int(index["tile_size"]):
		result.errors.append("Tile size is %d, the sheet needs %d: set the project tile size to %d in Sprite Fusion, then import the sheet again." % [size, index["tile_size"], index["tile_size"]])


## Cell (column, row) -> chunk symbol of the `path` layer. Errors go to `result`.
static func _read_cells(map: Dictionary, index: Dictionary, result: Result) -> Dictionary:
	var layers: Array = map.get("layers", [])
	var names := PackedStringArray()
	var path_layer: Dictionary = {}
	for layer: Dictionary in layers:
		names.append(str(layer.get("name", "")))
		if str(layer.get("name", "")).to_lower() == PATH_LAYER and path_layer.is_empty():
			path_layer = layer
	if path_layer.is_empty():
		result.errors.append("No layer named \"%s\" (layers found: %s). Draw the chunk on a layer called \"%s\"; a hidden layer is not exported." % [PATH_LAYER, ", ".join(names) if not names.is_empty() else "none", PATH_LAYER])
		return {}
	var cells := {}
	var tiles: Dictionary = index["tiles"]
	for tile: Dictionary in path_layer.get("tiles", []):
		var cell := Vector2i(int(tile.get("x", -1)), int(tile.get("y", -1)))
		var id := _tile_id(tile.get("id"))
		if not tiles.has(id):
			result.errors.append("Unknown tile id \"%s\" at column %d, row %d: it is not in the trench tileset." % [tile.get("id"), cell.x, cell.y])
			continue
		var info: Dictionary = tiles[id]
		if not bool(info["authorable_in_chunk"]):
			var kind_note: String = str(index["kinds"].get(info["kind"], {}).get("note", ""))
			result.errors.append("Tile `%s` at column %d, row %d cannot be in a chunk. %s" % [info["key"], cell.x, cell.y, kind_note])
			continue
		if cell.x < LEFT or cell.x > RIGHT or cell.y < 0:
			result.errors.append("Tile at column %d, row %d is outside the chunk: use columns 0 (left lane), 1 (center) and 2 (right lane), rows from 0." % [cell.x, cell.y])
			continue
		if cells.has(cell):
			result.errors.append("Two tiles on column %d, row %d of the path layer." % [cell.x, cell.y])
			continue
		cells[cell] = str(info["chunk_symbol"])
	return cells


## Sprite Fusion writes the id as a string ("12"); a number is accepted too. -1 when it is neither.
static func _tile_id(value: Variant) -> int:
	if value is String and (value as String).is_valid_int():
		return int(value)
	if (value is float or value is int) and float(value) == floorf(float(value)):
		return int(value)
	return -1


static func _row_count(cells: Dictionary) -> int:
	var last := 0
	for cell: Vector2i in cells:
		last = maxi(last, cell.y)
	return last + 1


## Plain rows join into one string part; consecutive fork rows join into one `left|right` part.
static func _parts_from_cells(cells: Dictionary, height: int, result: Result) -> PackedStringArray:
	var parts := PackedStringArray()
	var plain := ""
	var left := ""
	var right := ""
	for row in height:
		var has_left := cells.has(Vector2i(LEFT, row))
		var has_center := cells.has(Vector2i(CENTER, row))
		var has_right := cells.has(Vector2i(RIGHT, row))
		if has_center and not has_left and not has_right:
			if not left.is_empty():
				parts.append("%s|%s" % [left, right])
				left = ""
				right = ""
			plain += str(cells[Vector2i(CENTER, row)])
		elif has_left and has_right and not has_center:
			if not plain.is_empty():
				parts.append(plain)
				plain = ""
			left += str(cells[Vector2i(LEFT, row)])
			right += str(cells[Vector2i(RIGHT, row)])
		else:
			result.errors.append("Row %d: %s" % [row, _row_problem(has_left, has_center, has_right)])
	if result.errors.is_empty():
		if not plain.is_empty():
			parts.append(plain)
		if not left.is_empty():
			parts.append("%s|%s" % [left, right])
	return parts


static func _row_problem(has_left: bool, has_center: bool, has_right: bool) -> String:
	if not has_left and not has_center and not has_right:
		return "empty. Every row from 0 down to the last needs a tile (no gaps)."
	if has_center:
		return "a center tile cannot share a row with a lane tile. Use only the center, or both lanes."
	return "a fork row needs both lanes: draw a tile in column 0 and in column 2."


static func _build_def(meta: Dictionary, parts: PackedStringArray, height: int, result: Result) -> ChunkDef:
	var chunk_id := str(meta.get("id", ""))
	if chunk_id.is_empty():
		result.errors.append("A chunk id is required, for example B_FORK_03.")
		return null
	var from_id := meta_from_id(chunk_id)
	var zone := StringName(str(meta.get("zone", from_id["zone"])))
	var tag := StringName(str(meta.get("tag", from_id["tag"])))
	if not ZONES.has(zone):
		result.errors.append("Zone \"%s\" is unknown: use a, b, c or d (or an id like B_FORK_03)." % zone)
		return null
	if not ZONE_TAGS[zone].has(tag):
		result.errors.append("Tag \"%s\" does not belong to zone %s (zone %s uses: %s)." % [tag, String(zone).to_upper(), String(zone).to_upper(), _tag_list(zone)])
		return null
	if not result.errors.is_empty():
		return null
	var template := ChunkTemplate.from_info(_info(chunk_id, str(meta.get("title", chunk_id)), zone, tag, height, parts))
	var expected := ChunkAssembler.height_for(ZONES[zone], String(tag))
	if height != expected:
		result.errors.append("The chunk is %d rows tall, zone %s %s chunks are %d (ChunkAssembler.CHUNK_HEIGHTS)." % [height, String(zone).to_upper(), tag, expected])
	if not template.is_valid():
		result.errors.append("The core rejects this chunk (ChunkTemplate.is_valid is false).")
	if tag == &"fork" and not template.is_fork():
		result.errors.append("A fork chunk needs at least one fork row (a tile in both the left and the right lane).")
	if tag != &"fork" and template.is_fork():
		result.errors.append("Only zone B fork chunks may hold a fork row; tag %s cannot." % tag)
	if not RegEx.create_from_string("^[A-D]_[A-Z]+_[0-9][0-9]$").search(chunk_id):
		result.warnings.append("Id %s does not follow the ZONE_TAG_NN pattern of the existing chunks (A_ENTRY_01)." % chunk_id)
	if not result.errors.is_empty():
		return null
	var def := ChunkDef.new()
	def.id = StringName(chunk_id)
	def.title = str(meta.get("title", chunk_id))
	def.zone = zone
	def.tag = tag
	def.height = height
	def.parts = parts
	return def


static func _tag_list(zone: StringName) -> String:
	var names := PackedStringArray()
	for tag: StringName in ZONE_TAGS[zone]:
		names.append(String(tag))
	return ", ".join(names)


static func _info(chunk_id: String, title: String, zone: StringName, tag: StringName, height: int, parts: PackedStringArray) -> GameContent.ChunkInfo:
	var info := GameContent.ChunkInfo.new()
	info.id = StringName(chunk_id)
	info.title = title
	info.zone = zone
	info.tag = tag
	info.height = height
	info.parts = parts
	return info
