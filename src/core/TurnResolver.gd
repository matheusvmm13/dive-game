class_name TurnResolver
extends RefCounted

## The live state of one dive and the rules every card and tool acts through:
## oxygen, depth, backpack, walking, and end-of-turn tile triggers. Higher-level
## turn sequencing lives in TurnMachine; card effects live in `cards/`.

signal tiles_revealed(revealed: Array[TrenchTile])
signal tools_drawn(draw_count: int, keep_count: int)

const OUTCOME_OK := "ok"
const OUTCOME_BLACKOUT := "blackout"
const OUTCOME_EXTRACTED := "extracted"

const BACKPACK_SLOTS := 3
const VENT_OXYGEN := 2
const TOXIC_OXYGEN := 2

## Lift Bag: extra backpack slots for this dive only.
var backpack_bonus: int = 0

var run := RunState.new()
var trench := TrenchGraph.new()
var conveyor := ConveyorState.new()

var depth: int = 0
var o2: int = RunState.BASE_MAX_O2
var carried: Array[Treasure] = []
var extracted: bool = false
var blacked_out: bool = false

## Thermal Vent weight: applies to the turn after the vent, then clears.
var weight_penalty: int = 0
var weight_penalty_next: int = 0
## Rebreather L2: the next turn's treasure drain is waived (the base 1 remains).
var ignore_drain_next: bool = false

var turn_number: int = 0
var tool_used_this_turn: bool = false
## Salvage Magnet module: only the first pickup of a dive is made weightless.
var magnet_used: bool = false


func set_trench(graph: TrenchGraph) -> void:
	trench = graph


func set_carried(loot: Array[Treasure]) -> void:
	carried = loot


func max_o2() -> int:
	return run.max_o2()


# --- dive lifecycle ---------------------------------------------------------------

func start_dive() -> void:
	for treasure in carried:
		treasure.reset_dive_effects()
	for tile in trench.all_tiles():
		tile.restore_current()
		for treasure in tile.treasures:
			treasure.reset_dive_effects()
	depth = 0
	o2 = max_o2()
	carried = []
	extracted = false
	blacked_out = false
	weight_penalty = 0
	weight_penalty_next = 0
	ignore_drain_next = false
	turn_number = 0
	tool_used_this_turn = false
	magnet_used = false
	backpack_bonus = 0
	conveyor.reset_to_dive_default(run.belt_order())
	conveyor.max_power_cells = run.max_power_cells()
	conveyor.power_cells = mini(conveyor.power_cells, conveyor.max_power_cells)
	if run.has_module(SuitModules.CAPACITOR_HARNESS):
		conveyor.power_cells = maxi(conveyor.power_cells, mini(SuitModules.CAPACITOR_START_POWER_CELLS, conveyor.max_power_cells))


func is_over() -> bool:
	return extracted or blacked_out


func outcome() -> String:
	if blacked_out:
		return OUTCOME_BLACKOUT
	if extracted:
		return OUTCOME_EXTRACTED
	return OUTCOME_OK


# --- step 1: oxygen drain ---------------------------------------------------------

func next_turn_drain() -> int:
	var drain := 1
	if not ignore_drain_next:
		for treasure in carried:
			drain += treasure.effective_drain()
	return drain


## Starts a turn: drain oxygen (blackout at 0), rotate the vent weight, and make
## tools playable again.
func begin_turn() -> String:
	if is_over():
		return outcome()
	var drain := next_turn_drain()
	ignore_drain_next = false
	weight_penalty = weight_penalty_next
	weight_penalty_next = 0
	tool_used_this_turn = false
	o2 -= drain
	if o2 <= 0:
		o2 = 0
		blacked_out = true
	return outcome()


func end_turn() -> void:
	turn_number += 1


# --- backpack and weight ----------------------------------------------------------

func carried_weight() -> int:
	var weight := 0
	for treasure in carried:
		weight += treasure.effective_weight()
	return weight


## Weight that slows Level I Propellers: carried treasure, plus any vent penalty,
## minus Titanium Fins.
func propellers_weight() -> int:
	var weight := carried_weight() + weight_penalty
	if run.has_module(SuitModules.TITANIUM_FINS):
		weight -= 1
	return maxi(weight, 0)


func backpack_slots_used() -> int:
	var slots := 0
	var has_stack := false
	for treasure in carried:
		if treasure.stacked:
			has_stack = true
		else:
			slots += 1
	return slots + (1 if has_stack else 0)


func backpack_capacity() -> int:
	return BACKPACK_SLOTS + backpack_bonus


func backpack_has_room() -> bool:
	return backpack_slots_used() < backpack_capacity()


func carried_points() -> int:
	var total := 0
	for treasure in carried:
		total += treasure.points
	return total


func current_tile() -> TrenchTile:
	return trench.tile_at(depth)


func adjacent_tiles() -> Array[TrenchTile]:
	var tiles: Array[TrenchTile] = []
	for neighbour in [depth - 1, depth + 1]:
		var tile := trench.tile_at(neighbour)
		if tile != null:
			tiles.append(tile)
	return tiles


# --- tools (step 2) --------------------------------------------------------------

## Plays a held tool: one per turn, never once the dive is over. A refused use
## burns nothing and does not count as the turn's tool.
func use_tool(tool_id: String, target: ToolTarget) -> bool:
	if is_over() or tool_used_this_turn or not run.hand.has(tool_id):
		return false
	if not Tools.use(self, tool_id, target):
		return false
	run.hand.remove(tool_id)
	tool_used_this_turn = true
	return true


# --- movement ---------------------------------------------------------------------

func plan_walk(direction: int, points: int) -> WalkPlan:
	return WalkPlan.plan(trench, depth, direction, points)


func walk(direction: int, points: int) -> WalkPlan:
	var plan := plan_walk(direction, points)
	for smashed_depth in plan.smashed:
		trench.tile_at(smashed_depth).smash()
	depth = plan.end_depth
	for _vent in plan.vents:
		_trigger_vent()
	for _toxic in plan.toxics:
		_trigger_toxic()
	if plan.surfaced():
		extracted = true
	return plan


func _trigger_vent() -> void:
	o2 = mini(o2 + VENT_OXYGEN, max_o2())
	weight_penalty_next += 1


func _trigger_toxic() -> void:
	o2 -= TOXIC_OXYGEN
	if o2 <= 0:
		o2 = 0
		blacked_out = true


# --- step 5: tile triggers --------------------------------------------------------

## Resolves end-of-turn terrain. An Ocean Current pushes the diver exactly 1 tile
## (DECISIONS 0005), never chaining into the next current and stopping before coral,
## a Cable Snag or the trench ends. Returns the push direction, or 0.
func resolve_tiles() -> int:
	if is_over():
		return 0
	var tile := current_tile()
	if tile == null or not tile.has_current():
		return 0
	var direction := tile.current_dir
	var next := depth + direction
	if next < 0 or next > trench.length():
		return 0
	var target := trench.tile_at(next)
	if target != null and (target.has_coral or target.has_cable_snag):
		return 0
	walk(direction, 1)
	return direction


## Picks a lane of a fork. Allowed until the diver is inside the fork; keeping the
## lane already in use is always fine.
func choose_lane(fork_index: int, lane: int) -> bool:
	var forks := trench.forks()
	if fork_index < 0 or fork_index >= forks.size() or lane < 0 or lane > 1:
		return false
	var info := forks[fork_index]
	if info.chosen == lane:
		return true
	if depth >= info.start or info.lane_length(lane) == 0:
		return false
	return trench.choose_lane(fork_index, lane)


# --- shared card helpers ----------------------------------------------------------

## Picks up one treasure from the current tile into the backpack.
func pick_up(tile: TrenchTile, treasure: Treasure) -> void:
	## A pick-up always shows tier and identity; points stay known only if Sonar
	## or a face-up source already marked them (REQ-RELIC-005).
	treasure.known_identity = true
	tile.revealed = true
	tile.take(treasure)
	carried.append(treasure)
	if run.has_module(SuitModules.SALVAGE_MAGNET) and not magnet_used:
		magnet_used = true
		treasure.weightless = true


## Lifts a whole Ruin Stack into the backpack (one slot).
func pick_up_stack(tile: TrenchTile) -> void:
	for treasure in tile.take_stack():
		treasure.known = true
		treasure.known_identity = true
		carried.append(treasure)


## Takes one carried treasure out of the backpack. A treasure dropped from a Ruin
## Stack leaves the stack (the rest keeps its single slot).
func drop_carried(treasure: Treasure) -> void:
	carried.erase(treasure)
	treasure.stacked = false


func reveal_tiles(revealed: Array[TrenchTile]) -> void:
	for tile in revealed:
		tile.revealed = true
	tiles_revealed.emit(revealed)


func draw_tools(draw_count: int, keep_count: int) -> void:
	tools_drawn.emit(draw_count, keep_count)
