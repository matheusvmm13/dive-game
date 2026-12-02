class_name SalvageCard
extends RefCounted

## Salvage. Either pick up the treasure (or Lost Loot) on the current tile whose
## highest Dot Level is within reach, or drop one carried treasure on Empty Sand
## for oxygen. L2 reaches 2 dots higher and restores 2 more oxygen.
##
## Hidden relics (DECISIONS 0002): a too-weak Salvage reveals the tier, keeps the
## tile and spends the turn. A revealed relic that is too heavy, or any relic with
## a full backpack, is refused with no turn spent.

const LEVEL_TWO_BONUS := 2
const GADGET_DOT_THRESHOLD := 4


static func is_level_two(dive: TurnResolver) -> bool:
	return dive.run.level_of(ConveyorState.ID_SALVAGE) >= RunState.LEVEL_II


static func reach(dive: TurnResolver, strength: int) -> int:
	return strength + (LEVEL_TWO_BONUS if is_level_two(dive) else 0)


static func pickup_check(dive: TurnResolver, strength: int) -> String:
	var tile := dive.current_tile()
	if tile == null:
		return "Nothing to salvage here"
	if tile.has_sealed_case:
		if reach(dive, strength) < 2:
			return "Sealed Case needs Salvage strength 2"
		return ""
	if tile.treasures.is_empty():
		return "Nothing to salvage here"
	## Full backpack refuses before a hidden reveal (designer's call on CARD-005).
	if not dive.backpack_has_room():
		return "Backpack is full"
	var too_heavy := tile.highest_dots() > reach(dive, strength)
	if too_heavy and (tile.revealed or tile.is_lost_loot):
		return "Salvage strength %d cannot lift %d dots" % [reach(dive, strength), tile.highest_dots()]
	## Hidden and too heavy: legal play that reveals the tier (CARD-004).
	return ""


static func play_pickup(dive: TurnResolver, strength: int) -> void:
	var tile := dive.current_tile()
	if tile.has_sealed_case:
		tile.open_case()
		dive.conveyor.gain_power_cell()
		return
	var highest := tile.highest_dots()
	if highest > reach(dive, strength) and tile.is_unrevealed_mystery():
		tile.revealed = true
		return
	if tile.is_lost_loot:
		dive.pick_up_stack(tile)
	else:
		dive.pick_up(tile, tile.treasures[0])
	if is_level_two(dive) and highest >= GADGET_DOT_THRESHOLD:
		dive.draw_tools(1, 1)


static func drop_check(dive: TurnResolver, treasure_index: int) -> String:
	if treasure_index < 0 or treasure_index >= dive.carried.size():
		return "No such treasure to drop"
	var tile := dive.current_tile()
	if tile == null or not tile.is_empty_sand():
		return "Treasure can only be dropped on empty sand"
	return ""


static func play_drop(dive: TurnResolver, strength: int, treasure_index: int) -> void:
	var treasure := dive.carried[treasure_index]
	dive.drop_carried(treasure)
	dive.current_tile().put(treasure)
	dive.o2 = mini(dive.o2 + reach(dive, strength), dive.max_o2())
