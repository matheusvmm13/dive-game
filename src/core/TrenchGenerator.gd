class_name TrenchGenerator
extends RefCounted

## Builds a fresh Dive 1 trench per GDD §3. Fully determined by the seed.
##
## Main route: 24 rows in 4 zones of 6, 21 hidden treasures (tier = zone) and
## the single-file hazards. Fork lanes: the left (Safe) lane is the main-route
## row itself; the right (Risky) lane is extra tiles with upgraded loot, one
## Gadget Cache and one down-current. Risky loot is on top of the 21.

const ROWS := 24
const ZONE_ROWS := 6
const TIER_COUNTS := {1: 6, 2: 6, 3: 5, 4: 4}

const FORK_1_START := 8
const FORK_1_ROWS := 3
const FORK_2_START := 14
const FORK_2_ROWS := 4


static func zone_of(depth: int) -> int:
	return floori((depth - 1) / float(ZONE_ROWS)) + 1


static func generate(seed_value: int) -> TrenchGraph:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	var main := _main_rows(rng)
	_place_single_file_hazards(main, rng)

	var fork_1_left := main.slice(FORK_1_START - 1, FORK_1_START - 1 + FORK_1_ROWS)
	var fork_2_left := main.slice(FORK_2_START - 1, FORK_2_START - 1 + FORK_2_ROWS)
	fork_1_left[rng.randi_range(0, FORK_1_ROWS - 1)].add_current(Direction.UP, 1)
	fork_2_left[rng.randi_range(0, FORK_2_ROWS - 1)].add_vent()
	var fork_1_right := _risky_lane(FORK_1_ROWS, zone_of(FORK_1_START), 1, rng)
	var fork_2_right := _risky_lane(FORK_2_ROWS, zone_of(FORK_2_START), 2, rng)

	var graph := TrenchGraph.new()
	var depth := 1
	while depth <= ROWS:
		if depth == FORK_1_START:
			graph.add_fork(fork_1_left, fork_1_right)
			depth += FORK_1_ROWS
		elif depth == FORK_2_START:
			graph.add_fork(fork_2_left, fork_2_right)
			depth += FORK_2_ROWS
		else:
			graph.add_row(main[depth - 1])
			depth += 1
	return graph


## One tile per depth; each tier's treasures go on distinct rows of its band.
static func _main_rows(rng: RandomNumberGenerator) -> Array[TrenchTile]:
	var rows: Array[TrenchTile] = []
	for _i in ROWS:
		rows.append(TrenchTile.plain())
	for tier in TIER_COUNTS:
		var band := _shuffled(_depths_of_zone(tier), rng)
		for i in TIER_COUNTS[tier]:
			rows[band[i] - 1] = TrenchTile.with_treasure(_roll(tier, rng))
	return rows


## Currents and vents on single-file rows (never depth 1 or the last row).
## Fork-lane hazards are placed with the lanes.
static func _place_single_file_hazards(rows: Array[TrenchTile], rng: RandomNumberGenerator) -> void:
	var zone_1 := _shuffled(_range(2, 6), rng)
	rows[zone_1[0] - 1].add_current(Direction.UP, 1)
	var zone_2 := _shuffled([7, 11, 12], rng)
	rows[zone_2[0] - 1].add_vent()
	var zone_3 := _shuffled([13, 18], rng)
	rows[zone_3[0] - 1].add_current(Direction.DOWN, 1)
	var zone_4 := _shuffled(_range(19, ROWS - 1), rng)
	rows[zone_4[0] - 1].add_vent()
	rows[zone_4[1] - 1].add_current(Direction.DOWN, 2)
	rows[zone_4[2] - 1].add_current(Direction.UP, 2)


static func _risky_lane(row_count: int, zone_tier: int, down_strength: int, rng: RandomNumberGenerator) -> Array[TrenchTile]:
	var lane: Array[TrenchTile] = []
	for _i in row_count:
		lane.append(TrenchTile.with_treasure(_roll(zone_tier, rng)))
	var upgrade_order := _shuffled(_range(0, row_count - 1), rng)
	for i in rng.randi_range(1, 2):
		lane[upgrade_order[i]].treasures[0] = _roll(zone_tier + 1, rng)
	var feature_order := _shuffled(_range(0, row_count - 1), rng)
	lane[feature_order[0]].has_gadget_cache = true
	lane[feature_order[1]].add_current(Direction.DOWN, down_strength)
	return lane


static func _roll(tier: int, rng: RandomNumberGenerator) -> Treasure:
	var points: Vector2i = Treasure.POINT_RANGES[tier]
	return Treasure.of_tier(tier, rng.randi_range(points.x, points.y))


static func _depths_of_zone(zone: int) -> Array[int]:
	return _range((zone - 1) * ZONE_ROWS + 1, zone * ZONE_ROWS)


static func _range(first: int, last: int) -> Array[int]:
	var values: Array[int] = []
	for v in range(first, last + 1):
		values.append(v)
	return values


## Fisher-Yates driven by the passed RNG (Array.shuffle would use the global one).
static func _shuffled(items: Array[int], rng: RandomNumberGenerator) -> Array[int]:
	var out: Array[int] = items.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var kept: int = out[i]
		out[i] = out[j]
		out[j] = kept
	return out
