extends RefCounted

## Test-only builders.


static func sand_trench(rows: int) -> TrenchGraph:
	var g := TrenchGraph.new()
	for _i in rows:
		g.add(TrenchTile.sand())
	return g


## Rows 1..n from a spec string: "." sand, "1".."5" mystery of that many dots
## (lowest points), "c" coral, "v" vent, "<" up-current, ">" down-current.
static func trench(spec: String) -> TrenchGraph:
	var g := TrenchGraph.new()
	for ch in spec:
		match ch:
			".":
				g.add(TrenchTile.sand())
			"c":
				g.add(TrenchTile.coral())
			"v":
				g.add(TrenchTile.vent())
			"<":
				g.add(TrenchTile.current(Direction.UP))
			">":
				g.add(TrenchTile.current(Direction.DOWN))
			_:
				var dots := int(ch)
				g.add(TrenchTile.mystery(Treasure.of_dots(dots, Treasure.POINT_RANGES[dots].x)))
	return g


static func loot(count: int, dots: int = 1) -> Array[Treasure]:
	var items: Array[Treasure] = []
	for _i in count:
		items.append(Treasure.of_dots(dots, Treasure.POINT_RANGES[dots].x))
	return items


## A started dive on `spec` that has already paid the first turn's drain, so the
## player may act. Optionally starts at `depth`.
static func dive(spec: String, depth: int = 0) -> TurnResolver:
	var resolver := TurnResolver.new()
	resolver.set_trench(trench(spec))
	resolver.start_dive()
	resolver.depth = depth
	resolver.begin_turn()
	return resolver
