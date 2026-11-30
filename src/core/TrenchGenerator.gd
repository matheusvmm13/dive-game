class_name TrenchGenerator
extends RefCounted

## Builds a seeded, deterministic trench of the locked tile kinds. The locked rules
## fix the tile types but not their counts or layout, so these numbers are tunable
## placeholders: treasure gets richer with depth, the bottom tile is always a rich
## mystery (where a Ruin Stack lands), and the first tile is always safe.

const LENGTH := 14
const SHALLOW_END := 5
const MID_END := 10
const MYSTERIES := 7
const SHALLOW_MYSTERIES := 2
const MID_MYSTERIES := 3


static func generate(seed_value: int) -> TrenchGraph:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var layout: Array[TrenchTile] = []
	layout.resize(LENGTH)

	var mystery_depths: Array[int] = []
	mystery_depths.append_array(_sample(rng, range(1, SHALLOW_END + 1), SHALLOW_MYSTERIES))
	mystery_depths.append_array(_sample(rng, range(SHALLOW_END + 1, MID_END + 1), MID_MYSTERIES))
	mystery_depths.append(LENGTH)
	mystery_depths.append_array(_sample(rng, range(MID_END + 1, LENGTH), MYSTERIES - mystery_depths.size()))
	for depth in mystery_depths:
		layout[depth - 1] = _mystery_at(rng, depth)

	var free: Array[int] = []
	for depth in range(2, LENGTH + 1):
		if layout[depth - 1] == null:
			free.append(depth)
	_shuffle(rng, free)
	var hazards: Array[TrenchTile] = [
		TrenchTile.current(Direction.DOWN), TrenchTile.current(Direction.UP), TrenchTile.vent(),
		TrenchTile.coral(), TrenchTile.coral(),
	]
	for i in hazards.size():
		layout[free[i] - 1] = hazards[i]

	var graph := TrenchGraph.new()
	for tile in layout:
		graph.add(tile if tile != null else TrenchTile.sand())
	return graph


static func _mystery_at(rng: RandomNumberGenerator, depth: int) -> TrenchTile:
	var dots: int
	if depth <= SHALLOW_END:
		dots = rng.randi_range(1, 2)
	elif depth <= MID_END:
		dots = rng.randi_range(2, 4)
	elif depth == LENGTH:
		dots = rng.randi_range(4, 5)
	else:
		dots = rng.randi_range(3, 5)
	var points := rng.randi_range(Treasure.POINT_RANGES[dots].x, Treasure.POINT_RANGES[dots].y)
	return TrenchTile.mystery(Treasure.of_dots(dots, points))


static func _sample(rng: RandomNumberGenerator, depths: Array, count: int) -> Array[int]:
	var pool: Array[int] = []
	for depth in depths:
		pool.append(depth)
	_shuffle(rng, pool)
	return pool.slice(0, count)


static func _shuffle(rng: RandomNumberGenerator, items: Array[int]) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var held := items[i]
		items[i] = items[j]
		items[j] = held
