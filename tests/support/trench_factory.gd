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


## Everything a turn can change on the board, for both fork lanes.
static func tile_state(graph: TrenchGraph, lane_choices: Array[int]) -> String:
	var parts: PackedStringArray = []
	for entry in graph.all_tiles(lane_choices):
		var t: TrenchTile = entry.tile
		var loot := ",".join(t.treasures.map(func(x: Treasure): return "%d:%d:w%d:o%d:x%d" % [x.tier, x.points, int(x.weightless), int(x.o2_free), int(x.drain_exempt_this_turn)]))
		parts.append("%d[%s|sand%d|rev%d|stack%d|dorm%d|c%d.%d.f%d|v%d|g%d]" % [
			entry.depth, loot, int(t.empty_sand), int(t.revealed), int(t.is_ruin_stack),
			int(t.vent_dormant), t.current_dir, t.current_strength, int(t.current_flipped),
			int(t.has_vent), int(t.has_gadget_cache)])
	return " ".join(parts)


## Full dive state as one string; equal strings mean equal states.
static func fingerprint(tr: TurnResolver) -> String:
	var carried := ",".join(tr.carried.map(func(x: Treasure): return "%d:%d:w%d:o%d:x%d" % [x.tier, x.points, int(x.weightless), int(x.o2_free), int(x.drain_exempt_this_turn)]))
	return "d%d o%d ext%d blk%d tw%d/%d scr%d gad%d turn%d bat%d slots%s carried[%s] hand%s lanes%s | %s" % [
		tr.depth, tr.o2, int(tr.extracted), int(tr.blacked_out), tr.temp_weight, tr.next_turn_temp_weight,
		tr.scrubber_reduction, int(tr.gadget_used_this_turn), tr.turn_counter, tr.conveyor.batteries,
		str(tr.conveyor.slots), carried, str(tr.run.hand.gadgets), str(tr.lane_choices),
		tile_state(tr.trench, tr.lane_choices)]
