class_name TurnResolver
extends RefCounted

## Dive turn helpers for Wave A oxygen rules. Still Node-free RefCounted.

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


func start_dive() -> void:
	depth = 0
	o2 = MAX_O2
	carried = []
	scrubber_reduction = 0
	extracted = false
	blacked_out = false


func set_carried(items: Array[Dictionary]) -> void:
	carried = items.duplicate(true)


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
