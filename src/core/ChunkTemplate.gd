class_name ChunkTemplate
extends RefCounted

## One hand-authored chunk of trench, a few tiles tall. A chunk is a list of parts:
## a String of tile symbols (one tile per character, top to bottom) or a pair of equal
## strings, the left and right lane of a fork. Equal lanes mean the chunk is as tall
## on either route, so the zone depths always add up exactly.
##
## Symbols: `.` sand, `1`-`5` a relic slot (digit ignored; zone odds set the tier),
## `c` brittle coral, `v` thermal vent, `>` current pushing down, `<` current pushing
## up. Generated currents always push 1 (DECISIONS 0005).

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


static func from_info(info: GameContent.ChunkInfo) -> ChunkTemplate:
	var parts: Array = []
	for part in info.parts:
		if part.contains("|"):
			var lanes := part.split("|")
			parts.append([lanes[0], lanes[1]])
		else:
			parts.append(part)
	var zones := {&"a": Zone.A, &"b": Zone.B, &"c": Zone.C, &"d": Zone.D}
	return make(String(info.id), info.title, zones[info.zone], String(info.tag), parts)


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


## Adds the chunk's tiles to the end of `graph`, rolling each relic's tier from the
## zone odds, then identity and points (GDD section 5.7).
func build_into(graph: TrenchGraph, rng: RandomNumberGenerator) -> void:
	for part in parts:
		if part is String:
			for tile in _tiles(part, rng, graph.length()):
				graph.add(tile)
		else:
			var start := graph.length()
			graph.add_fork(_tiles(part[0], rng, start), _tiles(part[1], rng, start))


func _all_symbols(text: String) -> bool:
	for symbol in text:
		if not is_symbol(symbol):
			return false
	return true


static func _tiles(text: String, rng: RandomNumberGenerator, depth_before: int) -> Array[TrenchTile]:
	var lane: Array[TrenchTile] = []
	var index := 0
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
				var depth := depth_before + index + 1
				var zone := ChunkAssembler.zone_of_depth(depth)
				lane.append(TrenchTile.mystery(RelicSource.roll_treasure(zone, rng)))
		index += 1
	return lane
