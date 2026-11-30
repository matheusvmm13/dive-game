class_name TurnResolver
extends RefCounted

const MAX_O2 := 25

var depth: int = 0
var o2: int = MAX_O2
var carried: Array = []
var scrubber_reduction: int = 0
var extracted: bool = false
var blacked_out: bool = false


func start_dive() -> void:
	depth = 0
	o2 = MAX_O2
	carried = []
	scrubber_reduction = 0
	extracted = false
	blacked_out = false


func set_carried(items: Array) -> void:
	carried = items.duplicate(true)


func turn_o2_drain() -> int:
	var penalty_sum := 0
	for t in carried:
		penalty_sum += int(t.get("o2_penalty", 0))
	return 1 + penalty_sum


func apply_oxygen_drain() -> String:
	if extracted:
		return "extracted"
	var drain := maxi(1, turn_o2_drain() - scrubber_reduction)
	o2 -= drain
	if o2 <= 0:
		o2 = 0
		blacked_out = true
		return "blackout"
	return "ok"


func resolve_arrival_at_sub() -> String:
	# Immediate extraction check (Phase 2/3) jumps to DIVE_EXTRACT before Phase 4.
	depth = 0
	extracted = true
	return "extracted"


func rebreather_o2_gain(effective_strength: int) -> int:
	return effective_strength


func rebreather_cycle_net_o2(slot_s: int, drain_per_turn: int) -> int:
	# Playing from slot S moves card to slot 1; returning needs S-1 other turns.
	# Cycle length = S. Gain once = S. Min spend = S * drain_per_turn.
	var gain := rebreather_o2_gain(slot_s)
	var spent := slot_s * drain_per_turn
	return gain - spent
