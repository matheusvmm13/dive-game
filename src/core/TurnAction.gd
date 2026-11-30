class_name TurnAction
extends RefCounted

## One turn as data: an optional gadget (Phase 1) and one card play or recycle
## (Phase 2). Targets are named by index (tiles by TrenchGraph.flat_tiles(),
## treasures by position in `carried`) so the same action can be previewed on a
## clone and then executed on the real dive.

enum Kind { PROPELLERS, TOW_CABLE, SALVAGE, REBREATHER, SONAR, RECYCLE }

var kind: Kind = Kind.PROPELLERS
var slot: int = 0
var batteries: int = 0

var direction: int = Direction.DOWN
var spaces: int = 0
var quick_hook: int = ActionCards.QUICK_HOOK_NONE

var grab: bool = false
var drop_indices: Array[int] = []
var from_tile: int = -1
var second_tile: int = -1

var scan_tiles: Array[int] = []
var nudge_slot: int = 0

var gadget_id: String = ""
var gadget_slot: int = 0
var gadget_treasure: int = -1
var gadget_tile: int = -1


static func propellers(slot_index: int, batteries_spent: int, move_direction: int, move_spaces: int) -> TurnAction:
	var action := TurnAction.new()
	action.kind = Kind.PROPELLERS
	action.slot = slot_index
	action.batteries = batteries_spent
	action.direction = move_direction
	action.spaces = move_spaces
	return action


static func tow_cable(slot_index: int, batteries_spent: int, ascend_spaces: int, hook: int = ActionCards.QUICK_HOOK_NONE) -> TurnAction:
	var action := TurnAction.new()
	action.kind = Kind.TOW_CABLE
	action.slot = slot_index
	action.batteries = batteries_spent
	action.spaces = ascend_spaces
	action.quick_hook = hook
	return action


static func salvage(slot_index: int, batteries_spent: int, grab_loot: bool, drop: Array[int] = [], reach_tile: int = -1, extra_tile: int = -1) -> TurnAction:
	var action := TurnAction.new()
	action.kind = Kind.SALVAGE
	action.slot = slot_index
	action.batteries = batteries_spent
	action.grab = grab_loot
	action.drop_indices = drop
	action.from_tile = reach_tile
	action.second_tile = extra_tile
	return action


static func rebreather(slot_index: int, batteries_spent: int) -> TurnAction:
	var action := TurnAction.new()
	action.kind = Kind.REBREATHER
	action.slot = slot_index
	action.batteries = batteries_spent
	return action


static func sonar(slot_index: int, batteries_spent: int, targets: Array[int] = [], nudge: int = 0) -> TurnAction:
	var action := TurnAction.new()
	action.kind = Kind.SONAR
	action.slot = slot_index
	action.batteries = batteries_spent
	action.scan_tiles = targets
	action.nudge_slot = nudge
	return action


static func recycle(slot_index: int) -> TurnAction:
	var action := TurnAction.new()
	action.kind = Kind.RECYCLE
	action.slot = slot_index
	return action


## Adds the Phase 1 gadget; returns self so it chains onto a factory call.
func using_gadget(id: String, target_slot: int = 0, treasure_index: int = -1, tile_index: int = -1) -> TurnAction:
	gadget_id = id
	gadget_slot = target_slot
	gadget_treasure = treasure_index
	gadget_tile = tile_index
	return self
