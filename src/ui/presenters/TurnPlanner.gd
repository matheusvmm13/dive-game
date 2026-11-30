class_name TurnPlanner
extends RefCounted

## Tap-to-Preview / Tap-to-Confirm as a scene-free model. It holds what the
## player has selected (a card or recycle, battery spend, an armed gadget, card
## options) and turns it into TurnActions. Every preview is TurnMachine.simulate()
## and every commit is TurnMachine.execute(), so the screen can never disagree
## with the rules. Scenes only forward taps here and draw what it returns.

## Emitted whenever the selection, options or armed gadget change, so views can
## refresh their previews without polling.
signal changed

const NEED_NOTHING := 0
const NEED_SLOT := 1
const NEED_TILE := 2
const NEED_TREASURE := 3


## A tile the selected Propellers or Tow Cable play can reach, with its preview.
class Destination:
	var depth: int
	var column: int
	var flat_index: int
	var is_submarine: bool = false
	## The fork lane to switch to before moving, or -1 if the lane is unchanged.
	var fork_index: int = -1
	var lane: int = -1
	var action: TurnAction
	var report: TurnReport
	var highlight: int


var dive: TurnResolver

var slot: int = 0
var recycling: bool = false
var batteries: int = 0

var salvage_drop: bool = false
var drop_count: int = 1
var quick_hook: int = ActionCards.QUICK_HOOK_NONE

var gadget_id: String = ""
var gadget_slot: int = 0
var gadget_tile: int = -1
var gadget_treasure: int = -1

## The most recently committed play and where the diver was before it, for feedback.
var last_action: TurnAction = null
var last_depth_before: int = 0


func _init(resolver: TurnResolver) -> void:
	dive = resolver


## Points the planner at a new dive (a new run) and drops any selection.
func bind(resolver: TurnResolver) -> void:
	dive = resolver
	clear()


# --- selection ------------------------------------------------------------------

func has_selection() -> bool:
	return slot != 0


func selected_card_id() -> String:
	if slot < 1 or slot > dive.conveyor.slots.size():
		return ""
	return dive.conveyor.slots[slot - 1]


func is_targeted() -> bool:
	var card := selected_card_id()
	return not recycling and (card == ConveyorState.ID_PROPELLERS or card == ConveyorState.ID_TOW)


func clear() -> void:
	slot = 0
	recycling = false
	batteries = 0
	salvage_drop = false
	drop_count = 1
	quick_hook = ActionCards.QUICK_HOOK_NONE
	gadget_id = ""
	gadget_slot = 0
	gadget_tile = -1
	gadget_treasure = -1
	changed.emit()


## Returns the turn's report when this tap committed a play, otherwise null.
func tap_card(slot_index: int) -> TurnReport:
	if gadget_needs() == NEED_SLOT and gadget_slot == 0:
		if slot_index >= 1 and slot_index <= dive.conveyor.slots.size():
			gadget_slot = slot_index
			changed.emit()
		return null
	if slot == slot_index and not recycling:
		if is_targeted():
			_deselect()
			return null
		return confirm()
	_select(slot_index, false)
	return null


func tap_recycle(slot_index: int) -> TurnReport:
	if slot_index < 2 or slot_index > dive.conveyor.slots.size():
		return null
	if slot == slot_index and recycling:
		return confirm()
	_select(slot_index, true)
	return null


func set_batteries(spend: int) -> void:
	batteries = clampi(spend, 0, ConveyorState.MAX_SPEND_PER_TURN)
	changed.emit()


## Slots 1..k-1 slide right when the card in slot k is played.
func ghost_slots() -> Array[int]:
	var shifted: Array[int] = []
	for i in range(1, slot):
		shifted.append(i)
	return shifted


# --- card options -------------------------------------------------------------------

func toggle_salvage_mode() -> void:
	salvage_drop = not salvage_drop
	changed.emit()


func adjust_drop(delta: int) -> void:
	drop_count = clampi(drop_count + delta, 1, maxi(1, dive.carried.size()))
	changed.emit()


func quick_hook_available() -> bool:
	if selected_card_id() != ConveyorState.ID_TOW:
		return false
	var strength := dive.conveyor.effective_strength(slot, batteries)
	return ActionCards.quick_hook_available(strength, dive.run.level_of(ConveyorState.ID_TOW))


## None -> grab the treasure underfoot -> gain a battery. Only Power Winch at S >= 4.
func cycle_quick_hook() -> void:
	if quick_hook_available():
		quick_hook = (quick_hook + 1) % 3
		changed.emit()


# --- gadgets --------------------------------------------------------------------------

## Arms a gadget from the hand (or disarms it if it is already armed) and says
## what it still needs the player to tap.
func toggle_gadget(id: String) -> int:
	if gadget_id == id:
		_disarm_gadget()
		changed.emit()
		return NEED_NOTHING
	if not dive.run.hand.has(id):
		return NEED_NOTHING
	_disarm_gadget()
	gadget_id = id
	changed.emit()
	return gadget_needs()


func gadget_needs() -> int:
	match gadget_id:
		Gadgets.CONVEYOR_CLUTCH:
			return NEED_SLOT
		Gadgets.HYDRO_ANCHOR, Gadgets.MAGNETIC_GRAPPLE:
			return NEED_TILE
		Gadgets.BALLAST_BALLOON:
			return NEED_TREASURE
	return NEED_NOTHING


func gadget_ready() -> bool:
	if gadget_id == "":
		return false
	match gadget_needs():
		NEED_SLOT:
			return gadget_slot >= 1
		NEED_TILE:
			return gadget_tile >= 0
		NEED_TREASURE:
			return gadget_treasure >= 0
	return true


func tap_tile(flat_index: int) -> bool:
	if gadget_needs() != NEED_TILE or flat_index < 0 or flat_index >= dive.trench.flat_tiles().size():
		return false
	gadget_tile = flat_index
	changed.emit()
	return true


func tap_treasure(index: int) -> bool:
	if gadget_needs() != NEED_TREASURE or index < 0 or index >= dive.carried.size():
		return false
	gadget_treasure = index
	changed.emit()
	return true


## The conveyor as the player should see it: rearranged when the armed gadget
## (Clutch, Reverse Gear) is ready.
func display_slots() -> Array[String]:
	if not gadget_ready():
		return dive.conveyor.slot_names()
	var scratch := DiveClone.of(dive)
	if not scratch.use_gadget(gadget_id, _gadget_target(scratch)):
		return dive.conveyor.slot_names()
	return scratch.conveyor.slot_names()


# --- previews and commits -----------------------------------------------------------------

## Preview of a non-targeted selection (Rebreather, Sonar, Salvage, recycle).
func preview() -> TurnReport:
	if not has_selection() or is_targeted():
		return null
	var action := _build_action(Direction.DOWN, 0)
	return TurnMachine.simulate(dive, action) if action != null else null


func is_confirmable() -> bool:
	var report := preview()
	return report != null and report.legal


## Commits the selected non-targeted play. A refused play returns its report and
## leaves both the dive and the selection alone.
func confirm() -> TurnReport:
	var action := _build_action(Direction.DOWN, 0)
	if action == null:
		return TurnReport.illegal(TurnReport.REASON_GADGET, dive)
	last_action = action
	last_depth_before = dive.depth
	var report := TurnMachine.execute(dive, action)
	if report.legal:
		clear()
	return report


## Every row the selected Propellers / Tow Cable play can reach, each previewed.
func destinations() -> Array[Destination]:
	var found: Array[Destination] = []
	if not is_targeted() or (gadget_id != "" and not gadget_ready()):
		return found
	for cell in TrenchLayout.cells(dive):
		var destination := _evaluate(cell.depth, cell.column, cell.flat_index, false, cell.tile)
		if destination != null:
			found.append(destination)
	if dive.depth > 0:
		var home := _evaluate(0, TrenchLayout.CENTRE, -1, true, null)
		if home != null:
			found.append(home)
	return found


func tap_destination(destination: Destination) -> TurnReport:
	if destination.fork_index != -1:
		dive.choose_lane(destination.fork_index, destination.lane)
	last_action = destination.action
	last_depth_before = dive.depth
	var report := TurnMachine.execute(dive, destination.action)
	if report.legal:
		clear()
	return report


# --- internals ------------------------------------------------------------------------------

func _select(slot_index: int, recycle: bool) -> void:
	slot = slot_index
	recycling = recycle
	salvage_drop = false
	drop_count = 1
	quick_hook = ActionCards.QUICK_HOOK_NONE
	changed.emit()


func _deselect() -> void:
	slot = 0
	recycling = false
	changed.emit()


func _disarm_gadget() -> void:
	gadget_id = ""
	gadget_slot = 0
	gadget_tile = -1
	gadget_treasure = -1


func _gadget_target(on: TurnResolver) -> GadgetTarget:
	var target := GadgetTarget.new()
	target.slot = gadget_slot
	if gadget_treasure >= 0 and gadget_treasure < on.carried.size():
		target.treasure = on.carried[gadget_treasure]
	var flat := on.trench.flat_tiles()
	if gadget_tile >= 0 and gadget_tile < flat.size():
		target.tile = flat[gadget_tile]
	return target


## The action for the current selection, or null while an armed gadget still
## needs a target. Targeted cards take a direction and a number of rows.
func _build_action(direction: int, spaces: int) -> TurnAction:
	if gadget_id != "" and not gadget_ready():
		return null
	var action: TurnAction
	if recycling:
		action = TurnAction.recycle(slot)
	else:
		match selected_card_id():
			ConveyorState.ID_PROPELLERS:
				action = TurnAction.propellers(slot, batteries, direction, spaces)
			ConveyorState.ID_TOW:
				action = TurnAction.tow_cable(slot, batteries, spaces, quick_hook)
			ConveyorState.ID_SALVAGE:
				action = TurnAction.salvage(slot, batteries, not salvage_drop, _drop_indices() if salvage_drop else ([] as Array[int]))
			ConveyorState.ID_REBREATHER:
				action = TurnAction.rebreather(slot, batteries)
			ConveyorState.ID_SONAR:
				action = TurnAction.sonar(slot, batteries)
			_:
				return null
	if gadget_id != "":
		action.using_gadget(gadget_id, gadget_slot, gadget_treasure, gadget_tile)
	return action


## Dirtiest loot first: highest oxygen penalty, then heaviest.
func _drop_indices() -> Array[int]:
	var order: Array[int] = []
	for i in dive.carried.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int):
		var x := dive.carried[a]
		var y := dive.carried[b]
		return x.o2_penalty > y.o2_penalty or (x.o2_penalty == y.o2_penalty and x.weight > y.weight))
	return order.slice(0, mini(drop_count, order.size()))


func _evaluate(target_depth: int, column: int, flat_index: int, to_submarine: bool, tile: TrenchTile) -> Destination:
	var delta := target_depth - dive.depth
	if delta == 0:
		return null
	var card := selected_card_id()
	if card == ConveyorState.ID_TOW and delta > 0:
		return null
	var direction := Direction.DOWN if delta > 0 else Direction.UP
	var action := _build_action(direction, absi(delta))
	if action == null:
		return null

	var destination := Destination.new()
	destination.depth = target_depth
	destination.column = column
	destination.flat_index = flat_index
	destination.is_submarine = to_submarine
	destination.action = action

	var scratch := DiveClone.of(dive)
	var fork_index := _fork_containing(tile)
	if fork_index != -1:
		var lane := ForkBlock.RIGHT if column == TrenchLayout.RIGHT_LANE else ForkBlock.LEFT
		if scratch.lane_choices[fork_index] != lane:
			if not scratch.choose_lane(fork_index, lane):
				return null
			destination.fork_index = fork_index
			destination.lane = lane
	var report := TurnMachine.simulate(scratch, action)
	if not report.legal:
		return null
	destination.report = report
	destination.highlight = PreviewHighlights.classify(report)
	return destination


func _fork_containing(tile: TrenchTile) -> int:
	if tile == null:
		return -1
	var index := 0
	for segment in dive.trench.segments:
		if segment is ForkBlock:
			if segment.left.has(tile) or segment.right.has(tile):
				return index
			index += 1
	return -1
