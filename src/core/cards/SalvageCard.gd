class_name SalvageCard
extends RefCounted

## Salvage play. Grab the top treasure underfoot (or, with Reach Claw, on an
## adjacent tile) up to the tier limit, and/or drop carried treasures. Level II
## may Hot-Swap (drop one while grabbing one, on the tile being grabbed from).
## From S5 a second item and a battery bonus apply; from S6 the new loot's drain
## is ignored for the turn. Validated in full before any state changes.


static func play(dive: TurnResolver, slot_index: int, batteries_spent: int, grab: bool, drop: Array[Treasure] = [], from_tile: TrenchTile = null, second_from: TrenchTile = null) -> bool:
	var strength := dive.card_strength(ConveyorState.ID_SALVAGE, slot_index, batteries_spent)
	var here := dive.current_tile()
	if strength < 0 or here == null:
		return false
	var level := dive.run.level_of(ConveyorState.ID_SALVAGE)
	var adjacent := dive.adjacent_tiles()

	if from_tile != null and not (ActionCards.salvage_reach_available(strength, level) and adjacent.has(from_tile)):
		return false
	var source := here if from_tile == null else from_tile

	if not grab:
		if drop.is_empty() or from_tile != null or second_from != null:
			return false
	elif not drop.is_empty() and (level < RunState.LEVEL_II or drop.size() != 1 or second_from != null):
		return false

	var first: Treasure = null
	var second: Treasure = null
	if grab:
		first = source.top_treasure()
		if first == null or first.tier > ActionCards.salvage_max_tier(strength, level):
			return false
		if second_from != null:
			if not _second_source_is_legal(dive, strength, level, here, adjacent, second_from):
				return false
			second = _next_treasure(second_from, first)
			if second == null or second.tier > ActionCards.salvage_max_tier(strength, level):
				return false

	if not drop.is_empty():
		if drop.size() > strength or not dive.carries_all(drop):
			return false
		if not grab and not source.can_accept_drop(drop.size()):
			return false

	dive.commit_card(slot_index, batteries_spent)
	# Drop first so a swap on a Ruin Stack never empties (and converts) the stack.
	for treasure in drop:
		dive.carried.erase(treasure)
		source.put(treasure)
	if grab:
		dive.pick_up(source, first)
		if second != null:
			dive.pick_up(second_from, second)
		_apply_bonuses(dive, strength, level, [first, second])
	return true


static func _second_source_is_legal(dive: TurnResolver, strength: int, level: int, here: TrenchTile, adjacent: Array[TrenchTile], second_from: TrenchTile) -> bool:
	if not ActionCards.salvage_second_grab_available(strength, level):
		return false
	if level >= RunState.LEVEL_II:
		return second_from == here or adjacent.has(second_from)
	return second_from == here and here.is_ruin_stack


static func _next_treasure(tile: TrenchTile, excluding: Treasure) -> Treasure:
	for treasure in tile.treasures:
		if treasure != excluding:
			return treasure
	return null


static func _apply_bonuses(dive: TurnResolver, strength: int, level: int, grabbed: Array) -> void:
	var took_second := grabbed[1] != null
	for _i in ActionCards.salvage_battery_bonus(strength, level, took_second):
		dive.conveyor.gain_battery()
	if ActionCards.salvage_ignores_drain(strength):
		for treasure in grabbed:
			if treasure != null:
				treasure.drain_exempt_this_turn = true
