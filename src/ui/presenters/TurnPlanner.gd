class_name TurnPlanner
extends RefCounted

## Tap-to-Preview / Tap-to-Confirm as a scene-free model. It holds what the player
## has selected (a card or the flush, Power Cell spend, an armed gadget, card options)
## and turns it into TurnActions. Every preview is TurnMachine.simulate() and every
## commit is TurnMachine.execute(), so the screen can never disagree with the
## rules. Scenes only forward taps here and draw what it returns.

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
	## Row it is drawn on (see TrenchLayout.Cell.row).
	var row: int
	## CENTRE for plain tiles and the submarine, LEFT / RIGHT for a fork lane.
	var column: int = TrenchLayout.CENTRE
	var tile: TrenchTile = null
	## Coral depths the play smashes on the way (each costs a movement point).
	var smashed: Array[int] = []
	var is_submarine: bool = false
	## The play only smashes the Brittle Coral on this tile; the diver stays put.
	var smash_only: bool = false
	var action: TurnAction
	var report: TurnReport
	var highlight: int


var dive: TurnResolver

var slot: int = 0
var flushing: bool = false
var power_cells: int = 0

var salvage_drop: bool = false
## Carried treasure the Salvage drop gives up, or -1 for the cheapest one.
var drop_index: int = -1

var gadget_id: String = ""
var gadget_slot: int = 0
## Depth of the tile a gadget targets, or -1.
var gadget_tile: int = -1
var gadget_treasure: int = -1

## The most recently committed play and where the diver was before it, for feedback.
## The tile the player tapped once to preview; a second tap (or CONFIRM) commits it.
var focus: Destination = null

var last_action: TurnAction = null
var last_depth_before: int = 0
var last_o2_before: int = 0
var last_relics_before: int = 0


func _init(resolver: TurnResolver) -> void:
	dive = resolver


## Points the planner at a new dive (a new run) and drops any selection.
func bind(resolver: TurnResolver) -> void:
	dive = resolver
	clear()


# --- selection ------------------------------------------------------------------

func has_selection() -> bool:
	return slot != 0


## The card in the selected slot as the turn will see it: after an armed gadget
## (Clutch, Reverse Gear) has rearranged the belt.
func selected_card_id() -> String:
	var slots := display_slots() if gadget_id != "" else dive.conveyor.slots
	if slot < 1 or slot > slots.size():
		return ""
	return slots[slot - 1]


func is_targeted() -> bool:
	var card := selected_card_id()
	return not flushing and (card == ConveyorState.ID_PROPELLERS or card == ConveyorState.ID_TOW)


func clear() -> void:
	focus = null
	slot = 0
	flushing = false
	power_cells = 0
	salvage_drop = false
	drop_index = -1
	_disarm_gadget()
	changed.emit()


## Returns the turn's report when this tap committed a play, otherwise null.
func tap_card(slot_index: int) -> TurnReport:
	if slot_index < 1 or slot_index > dive.conveyor.slots.size():
		return null
	if gadget_needs() == NEED_SLOT and gadget_slot == 0:
		if slot_index >= 1 and slot_index <= dive.conveyor.slots.size():
			gadget_slot = slot_index
			changed.emit()
		return null
	if slot == slot_index and not flushing:
		if is_targeted():
			_deselect()
			return null
		return confirm()
	_select(slot_index, false)
	return null


## Flush Slot 3, 4 or 5 (5 earns a power_cell, 3 and 4 only cycle); a second tap on the
## same slot confirms. Slots 1-2, or slots the belt lacks, are ignored.
func tap_flush(slot_index: int = ConveyorState.POWER_CELL_FLUSH_SLOT) -> TurnReport:
	if not dive.conveyor.can_flush(slot_index):
		return null
	if slot == slot_index and flushing:
		return confirm()
	_select(slot_index, true)
	return null


## Power Cells to spend this turn, up to what is held. A flush spends none.
func set_power_cells(spend: int) -> void:
	focus = null
	power_cells = 0 if flushing else clampi(spend, 0, dive.conveyor.power_cells)
	changed.emit()


## Slots 1..k-1 slide right when the card in slot k is played.
func ghost_slots() -> Array[int]:
	var shifted: Array[int] = []
	for i in range(1, slot):
		shifted.append(i)
	return shifted


## The strength each sliding card grows from and to: (slot, slot + 1).
func shift_preview() -> Array[Vector2i]:
	var growth: Array[Vector2i] = []
	for shifted in ghost_slots():
		growth.append(Vector2i(shifted, shifted + 1))
	return growth


# --- card options -------------------------------------------------------------------

func toggle_salvage_mode() -> void:
	focus = null
	salvage_drop = not salvage_drop
	drop_index = -1
	changed.emit()


## The treasure a Salvage drop gives up: the chosen one, else the cheapest.
func drop_target() -> int:
	if drop_index >= 0 and drop_index < dive.carried.size():
		return drop_index
	var cheapest := -1
	for i in dive.carried.size():
		if cheapest == -1 or dive.carried[i].points < dive.carried[cheapest].points:
			cheapest = i
	return cheapest


# --- gadgets --------------------------------------------------------------------------

## Arms a gadget from the hand (or disarms it if it is already armed) and says
## what it still needs the player to tap.
func toggle_gadget(id: String) -> int:
	focus = null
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
			return gadget_tile >= 1
		NEED_TREASURE:
			return gadget_treasure >= 0
	return true


## A tap on trench row `depth` while a tile-targeting gadget is armed.
func tap_tile(depth: int) -> bool:
	if gadget_needs() != NEED_TILE or depth < 1 or depth > dive.trench.length():
		return false
	gadget_tile = depth
	changed.emit()
	return true


## A tap on a carried treasure: names it for an armed gadget, or picks which
## treasure a Salvage drop gives up.
func tap_treasure(index: int) -> bool:
	if index < 0 or index >= dive.carried.size():
		return false
	if gadget_needs() == NEED_TREASURE:
		gadget_treasure = index
	elif selected_card_id() == ConveyorState.ID_SALVAGE and salvage_drop and not flushing:
		drop_index = index
	else:
		return false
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

## Preview of the selection: the previewed tile for Propellers / Tow Cable (none
## until one is tapped), otherwise the card's own effect (Rebreather, Sonar, Salvage, flush).
func preview() -> TurnReport:
	if not has_selection():
		return null
	if is_targeted():
		return focus.report if focus != null else null
	var action := _build_action(Direction.DOWN, 0)
	return TurnMachine.simulate(dive, action) if action != null else null


## The action behind the current preview (for labels such as CYCLE), or null.
func previewed_action() -> TurnAction:
	if not has_selection():
		return null
	if is_targeted():
		return focus.action if focus != null else null
	return _build_action(Direction.DOWN, 0)


func is_confirmable() -> bool:
	var report := preview()
	return report != null and report.legal


## Commits the selected non-targeted play. A refused play returns its report and
## leaves both the dive and the selection alone.
func confirm() -> TurnReport:
	if is_targeted():
		return tap_destination(focus) if focus != null else TurnReport.illegal(TurnReport.REASON_TARGET, dive)
	var action := _build_action(Direction.DOWN, 0)
	if action == null:
		return TurnReport.illegal(TurnReport.REASON_GADGET, dive)
	_remember_before(action)
	var report := TurnMachine.execute(dive, action)
	if report.legal:
		clear()
	return report


## Every tile the selected Propellers / Tow Cable play can reach, each previewed.
## A tile in the lane of a fork not yet taken is reached by choosing that lane.
func destinations() -> Array[Destination]:
	var found: Array[Destination] = []
	if not is_targeted() or (gadget_id != "" and not gadget_ready()):
		return found
	var home := _evaluate(null)
	if home != null:
		found.append(home)
	for placement in dive.trench.placements():
		var destination := _evaluate(placement)
		if destination != null:
			found.append(destination)
	return found


## First tap on a reachable tile: show what it would do, without moving.
func focus_destination(destination: Destination) -> void:
	focus = destination
	changed.emit()


func is_focus(destination: Destination) -> bool:
	return focus != null and focus.depth == destination.depth and focus.column == destination.column


func tap_destination(destination: Destination) -> TurnReport:
	_remember_before(destination.action)
	var report := TurnMachine.execute(dive, destination.action)
	if report.legal:
		clear()
	return report


# --- internals ------------------------------------------------------------------------------

func _remember_before(action: TurnAction) -> void:
	last_action = action
	last_depth_before = dive.depth
	last_o2_before = dive.o2
	last_relics_before = dive.carried.size()


func _select(slot_index: int, flush: bool) -> void:
	focus = null
	slot = slot_index
	flushing = flush
	if flush:
		power_cells = 0
	salvage_drop = false
	drop_index = -1
	changed.emit()


func _deselect() -> void:
	focus = null
	slot = 0
	flushing = false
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
	target.tile = on.trench.tile_at(gadget_tile)
	return target


## The action for the current selection, or null while an armed gadget still
## needs a target. Targeted cards take a direction and a number of movement points.
func _build_action(direction: int, spaces: int) -> TurnAction:
	if gadget_id != "" and not gadget_ready():
		return null
	var action: TurnAction
	if flushing:
		action = TurnAction.flush(slot)
	else:
		match selected_card_id():
			ConveyorState.ID_PROPELLERS:
				action = TurnAction.propellers(slot, power_cells, direction, spaces)
			ConveyorState.ID_TOW:
				action = TurnAction.tow_cable(slot, power_cells, spaces)
			ConveyorState.ID_SALVAGE:
				action = TurnAction.salvage(slot, power_cells, not salvage_drop, drop_target() if salvage_drop else -1)
			ConveyorState.ID_REBREATHER:
				action = TurnAction.rebreather(slot, power_cells)
			ConveyorState.ID_SONAR:
				action = TurnAction.sonar(slot, power_cells)
			_:
				return null
	if gadget_id != "":
		action.using_gadget(gadget_id, gadget_slot, gadget_treasure, gadget_tile)
	return action


## The cheapest legal play that ends on a tile (null: the submarine): movement
## points equal to the distance, plus one for each Brittle Coral smashed on the way.
func _evaluate(placement: TrenchGraph.Placement) -> Destination:
	var target_depth := 0 if placement == null else placement.depth
	var delta := target_depth - dive.depth
	if delta == 0:
		return null
	var card := selected_card_id()
	if card == ConveyorState.ID_TOW and delta > 0:
		return null
	var scope := dive
	var switch_fork := -1
	var switch_lane := 0
	if placement != null and not placement.on_route:
		scope = DiveClone.of(dive)
		if not scope.choose_lane(placement.fork_index, placement.lane):
			return null
		switch_fork = placement.fork_index
		switch_lane = placement.lane
	var direction := Direction.DOWN if delta > 0 else Direction.UP
	var destination := _plan_to(scope, target_depth, direction, switch_fork, switch_lane)
	if destination == null:
		destination = _smash_only(scope, target_depth, direction, switch_fork, switch_lane)
	if destination != null and placement != null:
		destination.row = placement.row
		destination.tile = placement.tile
		if placement.lane == 0:
			destination.column = TrenchLayout.LEFT
		elif placement.lane == 1:
			destination.column = TrenchLayout.RIGHT
	return destination


func _plan_to(scope: TurnResolver, target_depth: int, direction: int, fork: int, lane: int) -> Destination:
	var distance := absi(target_depth - scope.depth)
	var most := distance + scope.trench.length()
	for spaces in range(distance, most + 1):
		var plan := scope.plan_walk(direction, spaces)
		if plan.end_depth != target_depth:
			continue
		var action := _build_action(direction, spaces)
		if action == null:
			return null
		if fork >= 0:
			action.choosing_lane(fork, lane)
		var report := TurnMachine.simulate(dive, action)
		if not report.legal:
			return null
		return _destination(target_depth, action, report, false, plan)
	return null


## A coral tile one step away that the available movement can only smash.
func _smash_only(scope: TurnResolver, target_depth: int, direction: int, fork: int, lane: int) -> Destination:
	var tile := scope.trench.tile_at(target_depth)
	if tile == null or not tile.has_coral or absi(target_depth - scope.depth) != 1:
		return null
	var action := _build_action(direction, 1)
	if action == null:
		return null
	if fork >= 0:
		action.choosing_lane(fork, lane)
	var report := TurnMachine.simulate(dive, action)
	if not report.legal:
		return null
	return _destination(target_depth, action, report, true, scope.plan_walk(direction, 1))


func _destination(target_depth: int, action: TurnAction, report: TurnReport, smash: bool, plan: WalkPlan) -> Destination:
	var destination := Destination.new()
	destination.depth = target_depth
	destination.is_submarine = target_depth == 0
	destination.smash_only = smash
	destination.smashed = plan.smashed.duplicate()
	destination.action = action
	destination.report = report
	destination.highlight = PreviewHighlights.classify(report)
	return destination
