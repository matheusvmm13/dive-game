extends RefCounted

## Test-only builders for trench layouts.


static func straight(rows: int) -> TrenchGraph:
	var g := TrenchGraph.new()
	for _i in rows:
		g.add_row(TrenchTile.plain())
	return g


static func resolver_on(graph: TrenchGraph, depth: int = 0) -> TurnResolver:
	var tr := TurnResolver.new()
	tr.set_trench(graph)
	tr.start_dive()
	tr.depth = depth
	return tr


static func weighted(count: int) -> Array[Treasure]:
	var items: Array[Treasure] = []
	for _i in count:
		items.append(Treasure.of_tier(1, 3))
	return items


static func tiles(count: int) -> Array[TrenchTile]:
	var lane: Array[TrenchTile] = []
	for _i in count:
		lane.append(TrenchTile.plain())
	return lane


## `before` single rows, one fork, then `after` single rows.
static func with_fork(before: int, left: Array[TrenchTile], right: Array[TrenchTile], after: int) -> TrenchGraph:
	var g := straight(before)
	g.add_fork(left, right)
	for _i in after:
		g.add_row(TrenchTile.plain())
	return g


## Stable text fingerprint of every tile (both fork lanes), for determinism checks.
static func describe(graph: TrenchGraph) -> String:
	var parts: PackedStringArray = []
	for entry in graph.all_tiles([]):
		var t: TrenchTile = entry.tile
		var loot := ",".join(t.treasures.map(func(x): return "%d:%d" % [x.tier, x.points]))
		parts.append("%d[%s|c%d.%d|v%d|g%d]" % [entry.depth, loot, t.current_dir, t.current_strength, int(t.has_vent), int(t.has_gadget_cache)])
	return " ".join(parts)
