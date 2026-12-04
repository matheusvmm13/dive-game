class_name DiveClone
extends RefCounted

## An independent copy of a whole dive, used to preview a turn. Nothing is shared
## with the original, and signals are not copied, so nothing listening to the
## original hears about the copy.


static func of(dive: TurnResolver) -> TurnResolver:
	var copy := TurnResolver.new()
	copy.run = dive.run.clone()
	copy.conveyor = dive.conveyor.clone()
	copy.trench = dive.trench.clone()
	copy.depth = dive.depth
	copy.o2 = dive.o2
	copy.extracted = dive.extracted
	copy.blacked_out = dive.blacked_out
	copy.weight_penalty = dive.weight_penalty
	copy.weight_penalty_next = dive.weight_penalty_next
	copy.ignore_drain_next = dive.ignore_drain_next
	copy.turn_number = dive.turn_number
	copy.tool_used_this_turn = dive.tool_used_this_turn
	copy.magnet_used = dive.magnet_used
	copy.backpack_bonus = dive.backpack_bonus
	for treasure in dive.carried:
		copy.carried.append(treasure.clone())
	return copy
