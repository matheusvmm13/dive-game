class_name TurnResolver
extends RefCounted

## Dive state and turn rules (oxygen, movement). Node-free so GUT can run it
## headless; the UI only calls into it.

const MAX_O2 := 25
const VENT_O2_GAIN := 2
const VENT_TEMP_WEIGHT := 1

const IMMUNE_NONE := 0
const IMMUNE_ALL := 1
const IMMUNE_DOWN := 2

const OUTCOME_OK := "ok"
const OUTCOME_BLACKOUT := "blackout"
const OUTCOME_EXTRACTED := "extracted"

var depth: int = 0
var o2: int = MAX_O2
var carried: Array[Treasure] = []
var scrubber_reduction: int = 0
var extracted: bool = false
var blacked_out: bool = false

var run := RunState.new()
var conveyor := ConveyorState.new()
var trench := TrenchGraph.new()
var lane_choices: Array[int] = []

## Extra weight from a vent, applied for exactly one turn.
var temp_weight: int = 0
var next_turn_temp_weight: int = 0

## Current Cut / Power Winch immunity, consumed by the next resolve_environment().
var _current_immunity: int = IMMUNE_NONE

## Salvage Magnet: the first treasure grabbed each dive weighs nothing.
var _weightless: Treasure = null
var _magnet_spent: bool = false


func set_trench(graph: TrenchGraph) -> void:
	trench = graph
	_reset_lane_choices()


## Lanes can only change while the player is above the fork's first row, so the
## route (and therefore depth) above the player never shifts under them.
func choose_lane(fork_index: int, lane: int) -> bool:
	if fork_index < 0 or fork_index >= lane_choices.size():
		return false
	if lane != ForkBlock.LEFT and lane != ForkBlock.RIGHT:
		return false
	if depth >= trench.fork_entry_depth(fork_index, lane_choices):
		return false
	lane_choices[fork_index] = lane
	return true


func start_dive() -> void:
	depth = 0
	o2 = max_o2()
	carried = []
	scrubber_reduction = 0
	extracted = false
	blacked_out = false
	temp_weight = 0
	next_turn_temp_weight = 0
	_current_immunity = IMMUNE_NONE
	_weightless = null
	_magnet_spent = false
	conveyor.reset_to_dive_default()
	if run.has_gear(PassiveGear.CAPACITOR_HARNESS):
		conveyor.batteries = maxi(conveyor.batteries, PassiveGear.CAPACITOR_START_BATTERIES)
	trench.reactivate_vents()
	_reset_lane_choices()


func set_carried(items: Array[Treasure]) -> void:
	carried = items.duplicate()


func max_o2() -> int:
	return PassiveGear.AUX_O2_TANK_MAX_O2 if run.has_gear(PassiveGear.AUX_O2_TANK) else MAX_O2


func total_weight() -> int:
	var weight := 0
	for t in carried:
		weight += 0 if t == _weightless else t.weight
	return weight + temp_weight


func trench_end() -> int:
	return trench.length(lane_choices)


func play_propellers(slot_index: int, batteries_spent: int, direction: int, spaces: int) -> bool:
	if direction != Direction.DOWN and direction != Direction.UP:
		return false
	return _play_move_card(ConveyorState.ID_PROPELLERS, slot_index, batteries_spent, direction, spaces)


## `quick_hook` (Power Winch, S >= 4) grabs the treasure underfoot or gains a
## battery before the ascent.
func play_tow_cable(slot_index: int, batteries_spent: int, spaces: int, quick_hook: int = ActionCards.QUICK_HOOK_NONE) -> bool:
	var before_move := Callable()
	if quick_hook != ActionCards.QUICK_HOOK_NONE:
		if not _can_play_card(ConveyorState.ID_TOW, slot_index, batteries_spent):
			return false
		var strength := conveyor.effective_strength(slot_index, batteries_spent)
		if not ActionCards.quick_hook_available(strength, run.level_of(ConveyorState.ID_TOW)):
			return false
		if quick_hook == ActionCards.QUICK_HOOK_GRAB:
			var tile := trench.tile_at(depth, lane_choices)
			var target: Treasure = tile.top_treasure() if tile != null else null
			if target == null:
				return false
			before_move = func(): _pick_up(tile, target)
		elif quick_hook == ActionCards.QUICK_HOOK_BATTERY:
			before_move = conveyor.gain_battery
		else:
			return false
	return _play_move_card(ConveyorState.ID_TOW, slot_index, batteries_spent, Direction.UP, spaces, before_move)


## Phase 3. Applies the terrain feature of the tile the action ended on. The
## current push is free (ignores weight) and never chains into another current.
## Vent weight set this turn becomes TempWeight for the next one.
func resolve_environment() -> void:
	if extracted:
		return
	var tile := trench.tile_at(depth, lane_choices)
	if tile != null:
		if tile.has_vent and not tile.vent_dormant:
			o2 = mini(max_o2(), o2 + VENT_O2_GAIN)
			next_turn_temp_weight = VENT_TEMP_WEIGHT
			tile.vent_dormant = true
		elif tile.has_current() and not _current_is_blocked(tile):
			_move(tile.current_dir, tile.current_strength)
	temp_weight = next_turn_temp_weight
	next_turn_temp_weight = 0
	_current_immunity = IMMUNE_NONE


## Grab the top treasure on the current tile (up to the tier limit) and/or drop
## carried treasures onto it. Level II may do both as a one-for-one Hot-Swap.
## Everything is validated before state changes.
func play_salvage(slot_index: int, batteries_spent: int, grab: bool, drop: Array[Treasure] = []) -> bool:
	if not _can_play_card(ConveyorState.ID_SALVAGE, slot_index, batteries_spent):
		return false
	var tile := trench.tile_at(depth, lane_choices)
	if tile == null or (not grab and drop.is_empty()):
		return false
	var strength := conveyor.effective_strength(slot_index, batteries_spent)
	var level := run.level_of(ConveyorState.ID_SALVAGE)
	if grab and not drop.is_empty() and (level < RunState.LEVEL_II or drop.size() != 1):
		return false
	var target: Treasure = null
	if grab:
		target = tile.top_treasure()
		if target == null or target.tier > ActionCards.salvage_max_tier(strength, level):
			return false
	if not drop.is_empty():
		if drop.size() > strength or not _carries_all(drop):
			return false
		if not grab and not tile.can_accept_drop(drop.size()):
			return false
	_commit_card(slot_index, batteries_spent)
	# Drop first so a swap on a Ruin Stack never empties (and converts) the stack.
	for treasure in drop:
		carried.erase(treasure)
		tile.put(treasure)
	if grab:
		_pick_up(tile, target)
	return true


func turn_o2_drain() -> int:
	var penalty_sum := 0
	for t in carried:
		penalty_sum += _o2_penalty_of(t)
	return 1 + penalty_sum


func apply_oxygen_drain() -> String:
	if extracted:
		return OUTCOME_EXTRACTED
	var drain := maxi(1, turn_o2_drain() - scrubber_reduction)
	o2 -= drain
	if o2 <= 0:
		o2 = 0
		blacked_out = true
		return OUTCOME_BLACKOUT
	return OUTCOME_OK


func resolve_arrival_at_sub() -> String:
	# Phase 2/3 extract check jumps to DIVE_EXTRACT before Phase 4 drain.
	depth = 0
	extracted = true
	return OUTCOME_EXTRACTED


func rebreather_o2_gain(effective_strength: int) -> int:
	return effective_strength


func rebreather_cycle_net_o2(slot_s: int, drain_per_turn: int) -> int:
	# Cycle length = S (play from S, then S-1 other turns to return). Gain = S.
	return rebreather_o2_gain(slot_s) - (slot_s * drain_per_turn)


## Validates everything before touching state so an illegal play is a no-op.
func _play_move_card(card_id: String, slot_index: int, batteries_spent: int, direction: int, spaces: int, before_move: Callable = Callable()) -> bool:
	if not _can_play_card(card_id, slot_index, batteries_spent):
		return false
	var strength := conveyor.effective_strength(slot_index, batteries_spent)
	if spaces < 0 or spaces > _max_move_spaces(card_id, strength):
		return false
	_commit_card(slot_index, batteries_spent)
	_grant_current_immunity(card_id, strength)
	if before_move.is_valid():
		before_move.call()
	_move(direction, spaces)
	return true


func _grant_current_immunity(card_id: String, strength: int) -> void:
	var level := run.level_of(card_id)
	if card_id == ConveyorState.ID_PROPELLERS and ActionCards.propellers_cuts_currents(strength, level):
		_current_immunity = IMMUNE_ALL
	elif card_id == ConveyorState.ID_TOW and level >= RunState.LEVEL_II:
		_current_immunity = IMMUNE_DOWN


func _pick_up(tile: TrenchTile, treasure: Treasure) -> void:
	tile.take(treasure)
	carried.append(treasure)
	if run.has_gear(PassiveGear.SALVAGE_MAGNET) and not _magnet_spent:
		_weightless = treasure
		_magnet_spent = true


func _o2_penalty_of(treasure: Treasure) -> int:
	if run.has_gear(PassiveGear.PRESSURE_EXOSUIT) and treasure.tier >= 3:
		return 1
	return treasure.o2_penalty


func _can_play_card(card_id: String, slot_index: int, batteries_spent: int) -> bool:
	return slot_index >= 1 and slot_index <= conveyor.slots.size() \
		and conveyor.slots[slot_index - 1] == card_id \
		and conveyor.can_spend_batteries(batteries_spent)


func _commit_card(slot_index: int, batteries_spent: int) -> void:
	conveyor.try_spend_batteries(batteries_spent)
	conveyor.play_card(slot_index)


func _carries_all(items: Array[Treasure]) -> bool:
	var remaining := carried.duplicate()
	for item in items:
		var index := remaining.find(item)
		if index == -1:
			return false
		remaining.remove_at(index)
	return true


func _current_is_blocked(tile: TrenchTile) -> bool:
	return _current_immunity == IMMUNE_ALL \
		or (_current_immunity == IMMUNE_DOWN and tile.current_dir == Direction.DOWN)


func _reset_lane_choices() -> void:
	lane_choices = []
	for _i in trench.fork_count():
		lane_choices.append(ForkBlock.LEFT)


func _max_move_spaces(card_id: String, strength: int) -> int:
	var level := run.level_of(card_id)
	if card_id == ConveyorState.ID_TOW:
		return ActionCards.tow_cable_ascend_spaces(strength, level)
	var fins := 1 if run.has_gear(PassiveGear.TITANIUM_FINS) else 0
	return ActionCards.propellers_move_spaces(strength, maxi(0, total_weight() - fins), level)


## Moves along the route, stopping at the submarine or TrenchEnd. Reaching
## depth 0 extracts immediately, before any Phase 4 drain.
func _move(direction: int, spaces: int) -> void:
	depth = clampi(depth + direction * spaces, 0, trench_end())
	if depth == 0:
		extracted = true
