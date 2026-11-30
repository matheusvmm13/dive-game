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


static func weighted(count: int) -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	for _i in count:
		items.append({"tier": 1, "weight": 1, "o2_penalty": 1, "points": 3})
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
