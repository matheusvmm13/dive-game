class_name DiveClone
extends RefCounted

## An independent copy of a whole dive, used to preview a turn. Nothing is
## shared with the original: tiles, treasures, conveyor, run state and hand are
## all copied, and signals are not, so nothing listening to the original hears
## about the copy.


static func of(dive: TurnResolver) -> TurnResolver:
	var copy := TurnResolver.new()
	copy.depth = dive.depth
	copy.o2 = dive.o2
	copy.scrubber_reduction = dive.scrubber_reduction
	copy.extracted = dive.extracted
	copy.blacked_out = dive.blacked_out
	copy.run = dive.run.clone()
	copy.conveyor = dive.conveyor.clone()
	copy.trench = dive.trench.clone()
	copy.lane_choices = dive.lane_choices.duplicate()
	copy.temp_weight = dive.temp_weight
	copy.next_turn_temp_weight = dive.next_turn_temp_weight
	copy.gadget_used_this_turn = dive.gadget_used_this_turn
	copy.turn_counter = dive.turn_counter
	copy.current_immunity = dive.current_immunity
	copy.magnet_spent = dive.magnet_spent
	for treasure in dive.carried:
		copy.carried.append(treasure.clone())
	return copy
