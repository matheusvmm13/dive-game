class_name TurnAction
extends RefCounted

## One turn as data: an optional gadget (step 2) and one card play or flush (step
## 3). Treasures are named by their position in `carried` and tiles by depth, so
## the same action can be previewed on a clone and then run on the real dive.

enum Kind { PROPELLERS, TOW_CABLE, SALVAGE, REBREATHER, SONAR, FLUSH }

var kind: Kind = Kind.PROPELLERS
var slot: int = 0
var power_cells: int = 0

var direction: int = Direction.DOWN
var spaces: int = 0

## Salvage: pick up what lies here, or drop the carried treasure at `drop_index`.
var pick_up: bool = true
var drop_index: int = -1

## Lane to take at a fork before the card is played (-1: keep the current route).
var fork_index: int = -1
var fork_lane: int = 0

var gadget_id: String = ""
var gadget_slot: int = 0
var gadget_treasure: int = -1
var gadget_tile: int = -1


static func propellers(slot_index: int, power_cells_spent: int, move_direction: int, move_spaces: int) -> TurnAction:
	var action := TurnAction.new()
	action.kind = Kind.PROPELLERS
	action.slot = slot_index
	action.power_cells = power_cells_spent
	action.direction = move_direction
	action.spaces = move_spaces
	return action


static func tow_cable(slot_index: int, power_cells_spent: int, pull: int) -> TurnAction:
	var action := TurnAction.new()
	action.kind = Kind.TOW_CABLE
	action.slot = slot_index
	action.power_cells = power_cells_spent
	action.spaces = pull
	return action


static func salvage(slot_index: int, power_cells_spent: int, pick: bool, drop: int = -1) -> TurnAction:
	var action := TurnAction.new()
	action.kind = Kind.SALVAGE
	action.slot = slot_index
	action.power_cells = power_cells_spent
	action.pick_up = pick
	action.drop_index = drop
	return action


static func rebreather(slot_index: int, power_cells_spent: int) -> TurnAction:
	var action := TurnAction.new()
	action.kind = Kind.REBREATHER
	action.slot = slot_index
	action.power_cells = power_cells_spent
	return action


static func sonar(slot_index: int, power_cells_spent: int) -> TurnAction:
	var action := TurnAction.new()
	action.kind = Kind.SONAR
	action.slot = slot_index
	action.power_cells = power_cells_spent
	return action


static func flush(slot_index: int) -> TurnAction:
	var action := TurnAction.new()
	action.kind = Kind.FLUSH
	action.slot = slot_index
	return action


## Adds the step 2 gadget; returns self so it chains onto a factory call.
func using_gadget(id: String, target_slot: int = 0, treasure_index: int = -1, tile_depth: int = -1) -> TurnAction:
	gadget_id = id
	gadget_slot = target_slot
	gadget_treasure = treasure_index
	gadget_tile = tile_depth
	return self


## Switches to `lane` of fork `fork` first; returns self so it chains.
func choosing_lane(fork: int, lane: int) -> TurnAction:
	fork_index = fork
	fork_lane = lane
	return self


## The card this action plays, or "" for a flush.
func card_id() -> String:
	match kind:
		Kind.PROPELLERS:
			return ConveyorState.ID_PROPELLERS
		Kind.TOW_CABLE:
			return ConveyorState.ID_TOW
		Kind.SALVAGE:
			return ConveyorState.ID_SALVAGE
		Kind.REBREATHER:
			return ConveyorState.ID_REBREATHER
		Kind.SONAR:
			return ConveyorState.ID_SONAR
	return ""
