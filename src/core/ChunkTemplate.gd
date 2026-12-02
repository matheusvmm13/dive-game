class_name ChunkTemplate
extends RefCounted

## One hand-authored chunk of trench, a few tiles tall. A chunk is a list of parts:
## a String of tile symbols (one tile per character, top to bottom) or a pair of equal
## strings, the left and right lane of a fork. Equal lanes mean the chunk is as tall
## on either route, so the zone depths always add up exactly.
##
## Symbols: `.` sand, `1`-`5` a mystery of that many dots, `c` brittle coral,
## `v` thermal vent, `>` current pushing down, `<` current pushing up. Only the
## locked tile kinds exist; generated currents always push 1 (DECISIONS 0005).
## Legacy chunk text that marked current strength is ignored.

enum Zone { A, B, C, D }

const TAG_ENTRY := "entry"
const TAG_FORK := "fork"
const TAG_OBSTACLE := "obstacle"
const TAG_RISK := "risk"
## The trimmed deep chunk of the 14-tile level: four tall, no hoard.
const TAG_RISK_LITE := "risk_lite"
const TAG_JACKPOT := "jackpot"

const SYMBOLS := ".12345cv<>"

var id: String
var title: String
var zone: int
var tag: String
var parts: Array = []


static func make(chunk_id: String, chunk_title: String, chunk_zone: int, chunk_tag: String, chunk_parts: Array) -> ChunkTemplate:
	var chunk := ChunkTemplate.new()
	chunk.id = chunk_id
	chunk.title = chunk_title
	chunk.zone = chunk_zone
	chunk.tag = chunk_tag
	chunk.parts = chunk_parts
	return chunk


static func is_symbol(symbol: String) -> bool:
	return symbol.length() == 1 and SYMBOLS.contains(symbol)


## Rows the chunk spans (a fork part counts one lane's length).
func height() -> int:
	var rows := 0
	for part in parts:
		rows += part.length() if part is String else part[0].length()
	return rows


func is_fork() -> bool:
	return parts.any(func(part) -> bool: return part is Array)


func is_valid() -> bool:
	if parts.is_empty() or height() == 0:
		return false
	for part in parts:
		if part is String:
			if part.is_empty() or not _all_symbols(part):
				return false
		elif part is Array and part.size() == 2:
			if part[0].is_empty() or part[0].length() != part[1].length():
				return false
			if not _all_symbols(part[0]) or not _all_symbols(part[1]):
				return false
		else:
			return false
	return true


## Adds the chunk's tiles to the end of `graph`, rolling each mystery's points inside
## its tier after the topology is fixed.
func build_into(graph: TrenchGraph, rng: RandomNumberGenerator) -> void:
	for part in parts:
		if part is String:
			for tile in _tiles(part, rng):
				graph.add(tile)
		else:
			graph.add_fork(_tiles(part[0], rng), _tiles(part[1], rng))


func _all_symbols(text: String) -> bool:
	for symbol in text:
		if not is_symbol(symbol):
			return false
	return true


static func _tiles(text: String, rng: RandomNumberGenerator) -> Array[TrenchTile]:
	var lane: Array[TrenchTile] = []
	for symbol in text:
		match symbol:
			".":
				lane.append(TrenchTile.sand())
			"c":
				lane.append(TrenchTile.coral())
			"v":
				lane.append(TrenchTile.vent())
			">":
				lane.append(TrenchTile.current(Direction.DOWN))
			"<":
				lane.append(TrenchTile.current(Direction.UP))
			_:
				var dots := int(symbol)
				var tier: Vector2i = Treasure.POINT_RANGES[dots]
				lane.append(TrenchTile.mystery(Treasure.of_dots(dots, rng.randi_range(tier.x, tier.y))))
	return lane
