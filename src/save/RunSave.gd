class_name RunSave
extends RefCounted

## The run file (ARCHITECTURE 3h). Numbers are written as JSON numbers except
## `rng_state` and `deck_rng_state`, which are decimal strings: JSON numbers are
## floats, and a 64-bit generator state would lose bits. The caller casts them
## back with `int(String(...))`.


static func capture(loop: RunLoop, point: String, meta: Dictionary) -> Dictionary:
	var resolver := loop.resolver
	return {
		"version": SaveStore.VERSION,
		"point": point,
		"seed": int(meta.get("seed", 0)),
		"level_index": int(meta.get("level_index", 0)),
		"run_seed": loop.state.run_seed,
		"stratum_seed": loop.state.stratum_seed,
		"rng_state": str(loop.state.rng.state),
		"deck_rng_state": str(loop.deck.rng().state),
		"stratum_index": loop.state.stratum_index,
		"dives_used": loop.state.dive_number,
		"stratum_ap": loop.state.archive_points,
		"run_ap": loop.state.run_ap,
		"trench": _trench_array(loop.trench),
		"lost_loot": _lost_loot(loop.trench),
		"belt": _strings(resolver.conveyor.slot_names()),
		"starting_belt": _strings(loop.state.starting_belt),
		"card_levels": loop.state.card_levels.duplicate(),
		"modules": _strings(loop.state.modules),
		"max_o2": loop.state.max_o2(),
		"o2": resolver.o2,
		"depth": resolver.depth,
		"turn_number": resolver.turn_number,
		"blacked_out": resolver.blacked_out,
		"extracted": resolver.extracted,
		"power_cells": resolver.conveyor.power_cells,
		"power_cell_cap": resolver.conveyor.max_power_cells,
		"tool_hand": _strings(loop.state.hand.tools),
		"unlocked_tools": _strings(loop.state.unlocked_tools),
		"bench": _bench_dict(loop),
		"found_this_run": _flags(loop.state.codex.found_relics),
		"codex_new_this_run": _flags(loop.state.codex.new_relics),
		"found_strata": _flags(loop.state.codex.found_strata),
		"new_strata": _flags(loop.state.codex.new_strata),
		"picks_earned_this_run": [],
		"training_lesson": int(meta.get("training_lesson", 0)),
		"run_over": loop.run_over,
		"run_won": loop.run_won,
		"level": _level_dict(loop.state.level),
	}


## A new loop at the saved moment. Null when the document has no trench.
## Does not call `begin_dive`: the saved oxygen is already the post-drain tank,
## and calling it again would drain a second time.
static func build(data: Dictionary) -> RunLoop:
	if typeof(data.get("trench")) != TYPE_ARRAY or typeof(data.get("level")) != TYPE_DICTIONARY:
		return null
	var level := _level_from(data["level"])
	var graph := _trench_from(data["trench"])
	var seed := int(data.get("seed", 0))
	var loop := RunLoop.new(graph, level, seed)
	var state := loop.state
	state.run_seed = int(data.get("run_seed", 0))
	state.stratum_seed = int(data.get("stratum_seed", 0))
	state.stratum_index = int(data.get("stratum_index", 0))
	state.archive_points = int(data.get("stratum_ap", 0))
	state.run_ap = int(data.get("run_ap", 0))
	state.dive_number = int(data.get("dives_used", 0))
	state.training = int(data.get("training_lesson", 0)) > 0
	state.max_o2_bonus = int(data.get("max_o2", RunState.BASE_MAX_O2)) - RunState.BASE_MAX_O2
	state.power_cell_slot_bonus = int(data.get("power_cell_cap", ConveyorState.BASE_MAX_POWER_CELLS)) - ConveyorState.BASE_MAX_POWER_CELLS
	state.card_levels = _int_dict(data.get("card_levels", {}))
	state.modules = _typed(data.get("modules", []))
	state.unlocked_tools = _typed(data.get("unlocked_tools", []))
	state.hand.tools = _typed(data.get("tool_hand", []))
	state.starting_belt = _typed(data.get("starting_belt", []))
	_apply_codex(state.codex, data)
	state.rng.seed = seed
	state.rng.state = int(String(data.get("rng_state", "0")))
	loop.deck.rng().seed = seed
	loop.deck.rng().state = int(String(data.get("deck_rng_state", "0")))
	var resolver := loop.resolver
	resolver.o2 = int(data.get("o2", state.max_o2()))
	resolver.depth = int(data.get("depth", 0))
	resolver.turn_number = int(data.get("turn_number", 0))
	resolver.blacked_out = bool(data.get("blacked_out", false))
	resolver.extracted = bool(data.get("extracted", false))
	resolver.conveyor.slots = _typed(data.get("belt", []))
	resolver.conveyor.power_cells = int(data.get("power_cells", 0))
	resolver.conveyor.max_power_cells = int(data.get("power_cell_cap", state.max_power_cells()))
	loop.run_over = bool(data.get("run_over", false))
	loop.run_won = bool(data.get("run_won", false))
	var point := String(data.get("point", ""))
	if point == "bench":
		_restore_bench(loop, data.get("bench"))
		state.dive_active = false
	elif point == "stratum_end":
		loop.phase = RunLoop.Phase.WON if state.archive_points >= state.level.quota else RunLoop.Phase.LOST
		state.dive_active = false
	else:
		loop.phase = RunLoop.Phase.DIVING
		state.dive_active = true
	return loop


static func _trench_array(graph: TrenchGraph) -> Array:
	var out: Array = []
	var placed := graph.placements()
	var index := 0
	while index < placed.size():
		var here: TrenchGraph.Placement = placed[index]
		if here.fork_index < 0:
			out.append(_tile_dict(here.tile))
			index += 1
			continue
		var info := graph.forks()[here.fork_index]
		var lanes: Array = []
		for lane in 2:
			var row: Array = []
			for tile in info.lane_tiles(lane):
				row.append(_tile_dict(tile))
			lanes.append(row)
		out.append({"kind": "fork", "chosen": info.chosen, "lanes": lanes})
		var fork_index := here.fork_index
		while index < placed.size() and placed[index].fork_index == fork_index:
			index += 1
	return out


static func _trench_from(rows: Array) -> TrenchGraph:
	var graph := TrenchGraph.new()
	for row in rows:
		var data: Dictionary = row
		if String(data.get("kind", "")) == "fork":
			var left: Array[TrenchTile] = []
			var right: Array[TrenchTile] = []
			var lanes: Array = data.get("lanes", [])
			if lanes.size() >= 1:
				for tile_data in lanes[0]:
					left.append(_tile_from(tile_data))
			if lanes.size() >= 2:
				for tile_data in lanes[1]:
					right.append(_tile_from(tile_data))
			var fork_index := graph.forks().size()
			graph.add_fork(left, right)
			var chosen := int(data.get("chosen", 0))
			if chosen != 0:
				graph.choose_lane(fork_index, chosen)
		else:
			graph.add(_tile_from(data))
	return graph


static func _tile_dict(tile: TrenchTile) -> Dictionary:
	var relics: Array = []
	for treasure in tile.treasures:
		relics.append(_treasure_dict(treasure))
	var first: Dictionary = relics[0] if not relics.is_empty() else {}
	return {
		"kind": _kind(tile),
		"tier": tile.highest_dots(),
		"relic_id": String(first.get("relic_id", "")),
		"points": int(first.get("points", 0)),
		"revealed": tile.revealed,
		"points_known": bool(first.get("known", false)),
		"current_dir": tile.current_dir,
		"current_flipped": tile.current_flipped,
		"relics": relics,
	}


static func _tile_from(data: Dictionary) -> TrenchTile:
	var relics := _treasures_from(data.get("relics", []))
	var tile: TrenchTile
	match String(data.get("kind", "sand")):
		"loot":
			tile = TrenchTile.lost_loot(relics)
		"case":
			tile = TrenchTile.sealed_case()
		"snag":
			tile = TrenchTile.cable_snag()
		"toxic":
			tile = TrenchTile.toxic_pocket()
		"silt":
			tile = TrenchTile.silt_cloud(relics[0])
		"coral":
			tile = TrenchTile.coral()
		"vent":
			tile = TrenchTile.vent()
		"current":
			tile = TrenchTile.current(int(data.get("current_dir", 1)))
		"relic":
			tile = TrenchTile.mystery(relics[0])
		_:
			tile = TrenchTile.sand()
	tile.revealed = bool(data.get("revealed", tile.revealed))
	tile.current_dir = int(data.get("current_dir", tile.current_dir))
	tile.current_flipped = bool(data.get("current_flipped", false))
	return tile


static func _kind(tile: TrenchTile) -> String:
	if tile.is_lost_loot:
		return "loot"
	if tile.has_sealed_case:
		return "case"
	if tile.has_cable_snag:
		return "snag"
	if tile.has_toxic_pocket:
		return "toxic"
	if tile.has_silt_cloud:
		return "silt"
	if tile.has_coral:
		return "coral"
	if tile.has_vent:
		return "vent"
	if tile.has_current():
		return "current"
	if tile.is_mystery():
		return "relic"
	return "sand"


static func _treasure_dict(treasure: Treasure) -> Dictionary:
	return {
		"dots": treasure.dots,
		"points": treasure.points,
		"relic_id": treasure.relic_id,
		"relic_name": treasure.relic_name,
		"affinity": treasure.affinity,
		"known": treasure.known,
		"known_identity": treasure.known_identity,
		"stacked": treasure.stacked,
		"weightless": treasure.weightless,
		"o2_free": treasure.o2_free,
	}


static func _treasure_from(data: Dictionary) -> Treasure:
	var treasure := Treasure.of_dots(int(data.get("dots", 1)), int(data.get("points", 2)))
	treasure.relic_id = String(data.get("relic_id", ""))
	treasure.relic_name = String(data.get("relic_name", ""))
	treasure.affinity = String(data.get("affinity", ""))
	treasure.known = bool(data.get("known", false))
	treasure.known_identity = bool(data.get("known_identity", false))
	treasure.stacked = bool(data.get("stacked", false))
	treasure.weightless = bool(data.get("weightless", false))
	treasure.o2_free = bool(data.get("o2_free", false))
	return treasure


static func _treasures_from(raw: Variant) -> Array[Treasure]:
	var found: Array[Treasure] = []
	if typeof(raw) != TYPE_ARRAY:
		return found
	for entry in raw:
		found.append(_treasure_from(entry))
	return found


static func _lost_loot(graph: TrenchGraph) -> Array:
	var out: Array = []
	for tile in graph.all_tiles():
		if tile.is_lost_loot:
			for treasure in tile.treasures:
				out.append(_treasure_dict(treasure))
	return out


static func _bench_dict(loop: RunLoop) -> Variant:
	if loop.bench == null:
		return null
	var relics: Array = []
	var choices: Array = []
	for index in loop.bench.relic_count():
		relics.append(_treasure_dict(loop.bench.relics[index]))
		choices.append(int(loop.bench.choice_of(index)))
	return {"relics": relics, "choices": choices}


static func _restore_bench(loop: RunLoop, raw: Variant) -> void:
	loop.phase = RunLoop.Phase.WORKBENCH
	if typeof(raw) != TYPE_DICTIONARY:
		return
	var relics := _treasures_from(raw.get("relics", []))
	if relics.is_empty():
		return
	loop.bench = SortingBench.new(relics, loop.state, loop.deck)
	var choices: Array = raw.get("choices", [])
	for index in choices.size():
		if int(choices[index]) == SortingBench.Choice.BANK:
			loop.bench.bank(index)


static func _level_dict(level: StratumConfig) -> Dictionary:
	return {
		"dives": level.dives,
		"quota": level.quota,
		"depth": level.depth,
		"index": level.index,
		"stratum_name": level.stratum_name,
		"story_beat": level.story_beat,
		"signature_hazard": level.signature_hazard,
	}


static func _level_from(data: Dictionary) -> StratumConfig:
	var level := StratumConfig.new(int(data.get("dives", 3)), int(data.get("quota", 27)), int(data.get("depth", 10)))
	level.index = int(data.get("index", 0))
	level.stratum_name = String(data.get("stratum_name", ""))
	level.story_beat = String(data.get("story_beat", ""))
	level.signature_hazard = String(data.get("signature_hazard", ""))
	return level


static func _apply_codex(codex: Codex, data: Dictionary) -> void:
	_set_flags(codex.found_relics, data.get("found_this_run", []))
	_set_flags(codex.new_relics, data.get("codex_new_this_run", []))
	_set_flags(codex.found_strata, data.get("found_strata", []))
	_set_flags(codex.new_strata, data.get("new_strata", []))


static func _set_flags(flags: Dictionary, ids: Variant) -> void:
	for key in flags.keys():
		flags[key] = false
	if typeof(ids) != TYPE_ARRAY:
		return
	for id in ids:
		var key := String(id)
		if flags.has(key):
			flags[key] = true


static func _flags(flags: Dictionary) -> Array:
	var ids: Array = []
	for key in flags.keys():
		if flags[key]:
			ids.append(String(key))
	ids.sort()
	return ids


static func _strings(values: Array) -> Array:
	var out: Array = []
	for value in values:
		out.append(String(value))
	return out


static func _typed(raw: Variant) -> Array[String]:
	var out: Array[String] = []
	if typeof(raw) != TYPE_ARRAY:
		return out
	for value in raw:
		out.append(String(value))
	return out


static func _int_dict(raw: Variant) -> Dictionary:
	var out := {}
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	for key in raw.keys():
		out[String(key)] = int(raw[key])
	return out
