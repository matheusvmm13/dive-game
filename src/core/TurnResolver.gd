class_name TurnResolver
extends RefCounted

## Dive state and turn rules (oxygen, movement). Node-free so GUT can run it
## headless; the UI only calls into it.

const MAX_O2 := 25

const OUTCOME_OK := "ok"
const OUTCOME_BLACKOUT := "blackout"
const OUTCOME_EXTRACTED := "extracted"

var depth: int = 0
var o2: int = MAX_O2
var carried: Array[Dictionary] = []
var scrubber_reduction: int = 0
var extracted: bool = false
var blacked_out: bool = false

var conveyor := ConveyorState.new()
var trench := TrenchGraph.new()
var lane_choices: Array[int] = []


func set_trench(graph: TrenchGraph) -> void:
	trench = graph


func start_dive() -> void:
	depth = 0
	o2 = MAX_O2
	carried = []
	scrubber_reduction = 0
	extracted = false
	blacked_out = false
	conveyor.reset_to_dive_default()


func set_carried(items: Array[Dictionary]) -> void:
	carried = items.duplicate(true)


func total_weight() -> int:
	var weight := 0
	for t in carried:
		weight += int(t.get("weight", 0))
	return weight


func trench_end() -> int:
	return trench.length(lane_choices)


func play_propellers(slot_index: int, batteries_spent: int, direction: int, spaces: int) -> bool:
	if direction != Direction.DOWN and direction != Direction.UP:
		return false
	return _play_move_card(ConveyorState.ID_PROPELLERS, slot_index, batteries_spent, direction, spaces)


func play_tow_cable(slot_index: int, batteries_spent: int, spaces: int) -> bool:
	return _play_move_card(ConveyorState.ID_TOW, slot_index, batteries_spent, Direction.UP, spaces)


func turn_o2_drain() -> int:
	var penalty_sum := 0
	for t in carried:
		penalty_sum += int(t.get("o2_penalty", 0))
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
	if slot_index < 1 or slot_index > conveyor.slots.size():
		return false
	if conveyor.slots[slot_index - 1] != card_id:
		return false
	if not conveyor.can_spend_batteries(batteries_spent):
		return false
	var strength := conveyor.effective_strength(slot_index, batteries_spent)
	if spaces < 0 or spaces > _max_move_spaces(card_id, strength):
		return false
	conveyor.try_spend_batteries(batteries_spent)
	conveyor.play_card(slot_index)
	_move(direction, spaces)
	return true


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
