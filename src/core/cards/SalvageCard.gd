class_name SalvageCard
extends RefCounted

## Salvage play: grab the top treasure underfoot (up to the tier limit) and/or
## drop carried treasures onto the tile. Level II may do both as a one-for-one
## Hot-Swap. Validated in full before any state changes.


static func play(dive: TurnResolver, slot_index: int, batteries_spent: int, grab: bool, drop: Array[Treasure] = []) -> bool:
	var strength := dive.card_strength(ConveyorState.ID_SALVAGE, slot_index, batteries_spent)
	var tile := dive.current_tile()
	if strength < 0 or tile == null or (not grab and drop.is_empty()):
		return false
	var level := dive.run.level_of(ConveyorState.ID_SALVAGE)
	if grab and not drop.is_empty() and (level < RunState.LEVEL_II or drop.size() != 1):
		return false
	var target: Treasure = null
	if grab:
		target = tile.top_treasure()
		if target == null or target.tier > ActionCards.salvage_max_tier(strength, level):
			return false
	if not drop.is_empty():
		if drop.size() > strength or not dive.carries_all(drop):
			return false
		if not grab and not tile.can_accept_drop(drop.size()):
			return false
	dive.commit_card(slot_index, batteries_spent)
	# Drop first so a swap on a Ruin Stack never empties (and converts) the stack.
	for treasure in drop:
		dive.carried.erase(treasure)
		tile.put(treasure)
	if grab:
		dive.pick_up(tile, target)
	return true
