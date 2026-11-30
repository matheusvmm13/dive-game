extends GutTest

func _resolver() -> TurnResolver:
	return TurnResolver.new()


func _treasure(tier: int, o2_penalty: int, points: int, weight: int = 1) -> Dictionary:
	return {
		"tier": tier,
		"weight": weight,
		"o2_penalty": o2_penalty,
		"points": points,
	}


func _carried_tier2_and_3() -> Array[Dictionary]:
	return [
		_treasure(2, 1, 8),
		_treasure(3, 2, 13),
	] as Array[Dictionary]


func test_turn_o2_drain_is_one_plus_sum_of_carried_penalties():
	var tr := _resolver()
	# Tier 2 (1) + Tier 3 (2) → drain 1+1+2 = 4
	tr.set_carried(_carried_tier2_and_3())
	assert_eq(tr.turn_o2_drain(), 4)


func test_phase_4_applies_drain_to_o2():
	var tr := _resolver()
	tr.start_dive()
	tr.o2 = 13
	tr.set_carried(_carried_tier2_and_3())
	var result := tr.apply_oxygen_drain()
	assert_eq(tr.o2, 9)
	assert_eq(result, TurnResolver.OUTCOME_OK)


func test_extract_at_depth_0_skips_phase_4_drain():
	# Arrive with 1 O2 and drain 6 → safe extract; O2 stays 1
	var tr := _resolver()
	tr.start_dive()
	tr.depth = 1
	tr.o2 = 1
	var haul: Array[Dictionary] = []
	for _i in 4:
		haul.append(_treasure(1, 1, 3))
	haul.append(_treasure(2, 1, 8))
	tr.set_carried(haul)
	assert_eq(tr.turn_o2_drain(), 6)
	var result := tr.resolve_arrival_at_sub()
	assert_eq(result, TurnResolver.OUTCOME_EXTRACTED)
	assert_eq(tr.o2, 1, "extract happens before Phase 4 drain")
	assert_eq(tr.depth, 0)


func test_rebreather_cycle_net_o2_never_positive_at_min_drain():
	# GDD: gain = S, cycle length = S, drain ≥ 1/turn → net ≤ 0
	var tr := _resolver()
	for slot_s in range(1, 6):
		assert_eq(tr.rebreather_o2_gain(slot_s), slot_s)
		var net := tr.rebreather_cycle_net_o2(slot_s, 1)
		assert_true(net <= 0, "slot %s cycle must not farm O2" % slot_s)
		assert_eq(net, 0, "at drain=1, net exactly 0 for slot %s" % slot_s)
