class_name TurnResolver
extends RefCounted

## Dive state and turn rules (oxygen, movement). Node-free so GUT can run it
## headless; the UI only calls into it.

const MAX_O2 := 25
const VENT_O2_GAIN := 2
const VENT_TEMP_WEIGHT := 1

const OUTCOME_OK := "ok"
const OUTCOME_BLACKOUT := "blackout"
const OUTCOME_EXTRACTED := "extracted"

var depth: int = 0
var o2: int = MAX_O2
var carried: Array[Treasure] = []
var scrubber_reduction: int = 0
var extracted: bool = false
var blacked_out: bool = false

var conveyor := ConveyorState.new()
var trench := TrenchGraph.new()
var lane_choices: Array[int] = []

## Extra weight from a vent, applied for exactly one turn.
var temp_weight: int = 0
var next_turn_temp_weight: int = 0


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
	o2 = MAX_O2
	carried = []
	scrubber_reduction = 0
	extracted = false
	blacked_out = false
	temp_weight = 0
	next_turn_temp_weight = 0
	conveyor.reset_to_dive_default()
	trench.reactivate_vents()
	_reset_lane_choices()


func set_carried(items: Array[Treasure]) -> void:
	carried = items.duplicate()


func total_weight() -> int:
	var weight := 0
	for t in carried:
		weight += t.weight
	return weight + temp_weight


func trench_end() -> int:
	return trench.length(lane_choices)


func play_propellers(slot_index: int, batteries_spent: int, direction: int, spaces: int) -> bool:
	if direction != Direction.DOWN and direction != Direction.UP:
		return false
	return _play_move_card(ConveyorState.ID_PROPELLERS, slot_index, batteries_spent, direction, spaces)


func play_tow_cable(slot_index: int, batteries_spent: int, spaces: int) -> bool:
	return _play_move_card(ConveyorState.ID_TOW, slot_index, batteries_spent, Direction.UP, spaces)


## Phase 3. Applies the terrain feature of the tile the action ended on. The
## current push is free (ignores weight) and never chains into another current.
## Vent weight set this turn becomes TempWeight for the next one.
func resolve_environment() -> void:
	if extracted:
		return
	var tile := trench.tile_at(depth, lane_choices)
	if tile != null:
		if tile.has_vent and not tile.vent_dormant:
			o2 = mini(MAX_O2, o2 + VENT_O2_GAIN)
			next_turn_temp_weight = VENT_TEMP_WEIGHT
			tile.vent_dormant = true
		elif tile.has_current():
			_move(tile.current_dir, tile.current_strength)
	temp_weight = next_turn_temp_weight
	next_turn_temp_weight = 0


## Grab the top treasure on the current tile (up to the tier limit) and/or drop
## carried treasures onto it. Everything is validated before state changes.
func play_salvage(slot_index: int, batteries_spent: int, grab: bool, drop: Array[Treasure] = []) -> bool:
	if not _can_play_card(ConveyorState.ID_SALVAGE, slot_index, batteries_spent):
		return false
	var tile := trench.tile_at(depth, lane_choices)
	if tile == null or (grab and not drop.is_empty()) or (not grab and drop.is_empty()):
		return false
	var strength := conveyor.effective_strength(slot_index, batteries_spent)
	var target: Treasure = null
	if grab:
		target = tile.top_treasure()
		if target == null or target.tier > ActionCards.salvage_max_tier(strength):
			return false
	elif drop.size() > strength or not _carries_all(drop) or not tile.can_accept_drop(drop.size()):
		return false
	_commit_card(slot_index, batteries_spent)
	if grab:
		tile.take(target)
		carried.append(target)
	else:
		for treasure in drop:
			carried.erase(treasure)
			tile.put(treasure)
	return true


func turn_o2_drain() -> int:
	var penalty_sum := 0
	for t in carried:
		penalty_sum += t.o2_penalty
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
func _play_move_card(card_id: String, slot_index: int, batteries_spent: int, direction: int, spaces: int) -> bool:
	if not _can_play_card(card_id, slot_index, batteries_spent):
		return false
	var strength := conveyor.effective_strength(slot_index, batteries_spent)
	if spaces < 0 or spaces > _max_move_spaces(card_id, strength):
		return false
	_commit_card(slot_index, batteries_spent)
	_move(direction, spaces)
	return true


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


func _reset_lane_choices() -> void:
	lane_choices = []
	for _i in trench.fork_count():
		lane_choices.append(ForkBlock.LEFT)


func _max_move_spaces(card_id: String, strength: int) -> int:
	if card_id == ConveyorState.ID_TOW:
		return ActionCards.tow_cable_ascend_spaces(strength)
	return ActionCards.propellers_move_spaces(strength, total_weight())


## Moves along the route, stopping at the submarine or TrenchEnd. Reaching
## depth 0 extracts immediately, before any Phase 4 drain.
func _move(direction: int, spaces: int) -> void:
	depth = clampi(depth + direction * spaces, 0, trench_end())
	if depth == 0:
		extracted = true
