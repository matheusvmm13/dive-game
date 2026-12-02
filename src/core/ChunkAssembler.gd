class_name ChunkAssembler
extends RefCounted

## Seeded four-zone chunk stitch for free levels (Spelunky / Downwell style). A level
## seed fixes which chunks are drawn and every loot roll, so the same seed always
## builds the same trench:
##
##   A Shallows      depths 1-4    1 entry chunk
##   B Mid-Trench    depths 5-10   1 fork chunk + 1 obstacle chunk, in random order
##   C Deep          depths 11-16  2 different high-risk chunks
##   D Abyss Floor   depths 17-18  1 jackpot chunk
##
## Early levels are shallower (the depth ramp, see StratumConfig): 10 tiles is zones A and
## B; 14 adds one trimmed, four-tall deep chunk (no abyss floor); 18 is the full stitch.
## The same seed always draws the same chunks and rolls the top of the trench the same
## way, so a deeper level only continues the shallower one. Nothing is padded.
##
## No chunk sits next to a copy of itself when the pool allows. Mystery points are
## rolled in-tier after the topology is chosen. Trench mutators are out of the MVP.

const A := ChunkTemplate.Zone.A
const B := ChunkTemplate.Zone.B
const C := ChunkTemplate.Zone.C
const D := ChunkTemplate.Zone.D

const ZONE_LENGTHS := {A: 4, B: 6, C: 6, D: 2}
## Every chunk in a zone is this tall, so picks fill a zone exactly.
const CHUNK_HEIGHTS := {A: 4, B: 3, C: 3, D: 2}
const ZONE_A_END := 4
const ZONE_B_END := 10
const ZONE_C_END := 16
const LENGTH := 18
const SHORT_LENGTH := 10
const MID_LENGTH := 14
## Height of the trimmed deep chunk.
const LITE_HEIGHT := 4


static func zone_of_depth(depth: int) -> int:
	if depth <= ZONE_A_END:
		return A
	if depth <= ZONE_B_END:
		return B
	return C if depth <= ZONE_C_END else D


## Rows a chunk of this zone and tag spans.
static func height_for(zone: int, tag: String) -> int:
	return LITE_HEIGHT if tag == ChunkTemplate.TAG_RISK_LITE else CHUNK_HEIGHTS[zone]


## The chunks a seed picks for a trench of `length` tiles (10, 14 or 18; other values
## snap down to the nearest step), top to bottom.
static func plan(seed_value: int, length: int = LENGTH) -> Array[ChunkTemplate]:
	return _chosen(_pick_all(_rng(seed_value)), length)


static func assemble(seed_value: int, length: int = LENGTH) -> TrenchGraph:
	var rng := _rng(seed_value)
	var graph := TrenchGraph.new()
	for chunk in _chosen(_pick_all(rng), length):
		chunk.build_into(graph, rng)
	return graph


static func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


static func _pick_all(rng: RandomNumberGenerator) -> Array[ChunkTemplate]:
	var picks: Array[ChunkTemplate] = []
	picks.append(_pick(rng, ChunkTemplate.Zone.A, ChunkTemplate.TAG_ENTRY, picks))
	var fork_first := rng.randi() % 2 == 0
	var mid_tags := [ChunkTemplate.TAG_FORK, ChunkTemplate.TAG_OBSTACLE]
	if not fork_first:
		mid_tags.reverse()
	for tag in mid_tags:
		picks.append(_pick(rng, B, tag, picks))
	for _i in 2:
		picks.append(_pick(rng, C, ChunkTemplate.TAG_RISK, picks))
	picks.append(_pick(rng, D, ChunkTemplate.TAG_JACKPOT, picks))
	picks.append(_pick(rng, C, ChunkTemplate.TAG_RISK_LITE, picks))
	return picks


## Every seed draws the same seven picks, so shallower levels share the top of deeper
## ones. Short: A, B, B. Mid: A, B, B and the trimmed deep chunk (the last pick).
## Full: A, B, B, C, C, D.
static func _chosen(picks: Array[ChunkTemplate], length: int) -> Array[ChunkTemplate]:
	var chosen: Array[ChunkTemplate] = []
	for index in 3:
		chosen.append(picks[index])
	if length >= LENGTH:
		for index in range(3, 6):
			chosen.append(picks[index])
	elif length >= MID_LENGTH:
		chosen.append(picks[6])
	return chosen


## A random chunk of the pool that has not been picked yet (if the pool allows), so no
## chunk ever sits next to a copy of itself and the two deep chunks differ.
static func _pick(rng: RandomNumberGenerator, zone: int, tag: String, picked: Array[ChunkTemplate]) -> ChunkTemplate:
	var pool := ChunkLibrary.pool(zone, tag)
	var candidates: Array[ChunkTemplate] = []
	for chunk in pool:
		if not picked.any(func(earlier: ChunkTemplate) -> bool: return earlier.id == chunk.id):
			candidates.append(chunk)
	if candidates.is_empty():
		candidates = pool
	return candidates[rng.randi_range(0, candidates.size() - 1)]
