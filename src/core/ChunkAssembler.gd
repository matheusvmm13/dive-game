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


static func zone_of_depth(depth: int) -> int:
	if depth <= ZONE_A_END:
		return A
	if depth <= ZONE_B_END:
		return B
	return C if depth <= ZONE_C_END else D


## The chunks a seed picks, top to bottom.
static func plan(seed_value: int) -> Array[ChunkTemplate]:
	return _pick_all(_rng(seed_value))


static func assemble(seed_value: int) -> TrenchGraph:
	var rng := _rng(seed_value)
	var graph := TrenchGraph.new()
	for chunk in _pick_all(rng):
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
	return picks


## A random chunk from the pool that is not the one just picked (if the pool allows),
## and, in the deep zone, not a repeat of the first risk chunk.
static func _pick(rng: RandomNumberGenerator, zone: int, tag: String, picked: Array[ChunkTemplate]) -> ChunkTemplate:
	var pool := ChunkLibrary.pool(zone, tag)
	var candidates: Array[ChunkTemplate] = []
	for chunk in pool:
		if picked.is_empty() or chunk.id != picked[picked.size() - 1].id:
			if not picked.any(func(earlier: ChunkTemplate) -> bool: return earlier.id == chunk.id):
				candidates.append(chunk)
	if candidates.is_empty():
		candidates = pool
	return candidates[rng.randi_range(0, candidates.size() - 1)]
