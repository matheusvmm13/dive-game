extends GutTest

func _resolver():
	var script = load("res://src/core/TurnResolver.gd")
	assert_not_null(script, "TurnResolver.gd must exist")
	assert_true(script.can_instantiate())
	return script.new()


func test_turn_o2_drain_is_one_plus_sum_of_carried_penalties():
	var tr = _resolver()
	assert_true(tr.has_method("turn_o2_drain"))
	# Tier 2 (penalty 1) + Tier 3 (penalty 2) → drain 1+1+2 = 4
	tr.set_carried([
		{"tier": 2, "weight": 1, "o2_penalty": 1, "points": 8},
		{"tier": 3, "weight": 1, "o2_penalty": 2, "points": 13},
	])
	assert_eq(tr.turn_o2_drain(), 4)


func test_phase_4_applies_drain_to_o2():
	var tr = _resolver()
	tr.start_dive()
	tr.o2 = 13
	tr.set_carried([
		{"tier": 2, "weight": 1, "o2_penalty": 1, "points": 8},
		{"tier": 3, "weight": 1, "o2_penalty": 2, "points": 13},
	])
	assert_true(tr.has_method("apply_oxygen_drain"))
	var result = tr.apply_oxygen_drain()
	assert_eq(tr.o2, 9)
	assert_eq(result, "ok")


func test_extract_at_depth_0_skips_phase_4_drain():
	# Arrive with 1 O2 carrying drain 5 → safe extract; O2 stays 1
	var tr = _resolver()
	tr.start_dive()
	tr.depth = 1
	tr.o2 = 1
	tr.set_carried([
		{"tier": 1, "weight": 1, "o2_penalty": 1, "points": 3},
		{"tier": 1, "weight": 1, "o2_penalty": 1, "points": 3},
		{"tier": 1, "weight": 1, "o2_penalty": 1, "points": 3},
		{"tier": 1, "weight": 1, "o2_penalty": 1, "points": 3},
		{"tier": 2, "weight": 1, "o2_penalty": 1, "points": 8},
	])
	assert_eq(tr.turn_o2_drain(), 6)
	assert_true(tr.has_method("resolve_arrival_at_sub"))
	var result = tr.resolve_arrival_at_sub()
	assert_eq(result, "extracted")
	assert_eq(tr.o2, 1, "extract happens before Phase 4 drain")
	assert_eq(tr.depth, 0)


func test_rebreather_cycle_net_o2_never_positive_at_min_drain():
	# GDD proof: from slot S, gain = S; cycle length S; drain ≥ 1/turn → net ≤ 0
	var tr = _resolver()
	assert_true(tr.has_method("rebreather_o2_gain"))
	assert_true(tr.has_method("rebreather_cycle_net_o2"))
	for slot_s in range(1, 6):
		var gain = tr.rebreather_o2_gain(slot_s)
		assert_eq(gain, slot_s)
		var net = tr.rebreather_cycle_net_o2(slot_s, 1)
		assert_true(net <= 0, "slot %s cycle must not farm O2" % slot_s)
		assert_eq(net, 0, "at drain=1, net exactly 0 for slot %s" % slot_s)
