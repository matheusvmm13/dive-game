class_name ChunkLibrary
extends RefCounted

## The pool of hand-authored chunks (twelve of the 12-15 planned). Each zone draws
## from its own tagged pool; see ChunkAssembler for how they are stitched.

const A := ChunkTemplate.Zone.A
const B := ChunkTemplate.Zone.B
const C := ChunkTemplate.Zone.C
const D := ChunkTemplate.Zone.D

static var _chunks: Array[ChunkTemplate] = []


static func all() -> Array[ChunkTemplate]:
	if _chunks.is_empty():
		_chunks = _author()
	return _chunks


static func pool(zone: int, tag: String) -> Array[ChunkTemplate]:
	var found: Array[ChunkTemplate] = []
	for chunk in all():
		if chunk.zone == zone and chunk.tag == tag:
			found.append(chunk)
	return found


static func by_id(chunk_id: String) -> ChunkTemplate:
	for chunk in all():
		if chunk.id == chunk_id:
			return chunk
	return null


static func _author() -> Array[ChunkTemplate]:
	return [
		# A Shallows (4 tiles): gentle, 1-2 dot loot, no hazards.
		ChunkTemplate.make("A_ENTRY_01", "Sandy Steps", A, ChunkTemplate.TAG_ENTRY, [".1.2"]),
		ChunkTemplate.make("A_ENTRY_02", "Kelp Drift", A, ChunkTemplate.TAG_ENTRY, ["1.2."]),
		# B Mid-Trench (3 tiles): a fork, or an obstacle, with 2-3 dot loot.
		ChunkTemplate.make("B_FORK_01", "The Greedy Fork", B, ChunkTemplate.TAG_FORK, [["...", "232"]]),
		ChunkTemplate.make("B_FORK_02", "Coral Split", B, ChunkTemplate.TAG_FORK, [[".1.", "2c3"]]),
		ChunkTemplate.make("B_OBS_01", "Coral Gate", B, ChunkTemplate.TAG_OBSTACLE, ["2c2"]),
		ChunkTemplate.make("B_OBS_02", "Rip Current", B, ChunkTemplate.TAG_OBSTACLE, ["2>3"]),
		# C Deep (3 tiles): vents and 3-4 dot loot.
		ChunkTemplate.make("C_RISK_01", "Vent Stack", C, ChunkTemplate.TAG_RISK, ["3v4"]),
		ChunkTemplate.make("C_RISK_02", "Boiler Shelf", C, ChunkTemplate.TAG_RISK, ["v34"]),
		# C trimmed (4 tiles): the only deep chunk of the 14-tile level; a vent, no 5-dot hoard.
		ChunkTemplate.make("C_LITE_01", "Warm Ledge", C, ChunkTemplate.TAG_RISK_LITE, ["3v.4"]),
		ChunkTemplate.make("C_LITE_02", "Cinder Step", C, ChunkTemplate.TAG_RISK_LITE, ["4.v3"]),
		# D Abyss Floor (2 tiles): a 4-5 dot hoard guarded by a current pushing up.
		ChunkTemplate.make("D_JACKPOT_01", "Guarded Hoard", D, ChunkTemplate.TAG_JACKPOT, ["<5"]),
		ChunkTemplate.make("D_JACKPOT_02", "Undertow Cache", D, ChunkTemplate.TAG_JACKPOT, ["<4"]),
	]
