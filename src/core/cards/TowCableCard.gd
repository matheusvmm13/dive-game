class_name TowCableCard
extends RefCounted

## Tow Cable play: ascend only, ignoring carried weight. Level II adds the
## Quick-Hook (grab the treasure underfoot, or a battery) before the ascent.


static func play(dive: TurnResolver, slot_index: int, batteries_spent: int, spaces: int, quick_hook: int = ActionCards.QUICK_HOOK_NONE) -> bool:
	var strength := dive.card_strength(ConveyorState.ID_TOW, slot_index, batteries_spent)
	if strength < 0:
		return false
	var level := dive.run.level_of(ConveyorState.ID_TOW)
	if spaces < 0 or spaces > ActionCards.tow_cable_ascend_spaces(strength, level):
		return false
	var before_move := Callable()
	if quick_hook != ActionCards.QUICK_HOOK_NONE:
		if not ActionCards.quick_hook_available(strength, level):
			return false
		if quick_hook == ActionCards.QUICK_HOOK_GRAB:
			var tile := dive.current_tile()
			var target: Treasure = tile.top_treasure() if tile != null else null
			if target == null:
				return false
			before_move = func(): dive.pick_up(tile, target)
		elif quick_hook == ActionCards.QUICK_HOOK_BATTERY:
			before_move = dive.conveyor.gain_battery
		else:
			return false
	dive.commit_card(slot_index, batteries_spent)
	if level >= RunState.LEVEL_II:
		dive.grant_current_immunity(TurnResolver.IMMUNE_DOWN)
	if before_move.is_valid():
		before_move.call()
	dive.move(Direction.UP, spaces)
	return true
