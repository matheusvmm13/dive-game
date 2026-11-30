extends GutTest

func _conveyor():
	var script = load("res://src/core/ConveyorState.gd")
	assert_not_null(script, "ConveyorState.gd must exist")
	return script.new()

func test_default_dive_start_order():
	var c = _conveyor()
	c.reset_to_dive_default()
	assert_eq(c.slot_names(), [
		"TowCable", "Rebreather", "Salvage", "Sonar", "Propellers"
	])


func test_play_slot_5_moves_propellers_to_slot_1_and_shifts_left():
	var c = _conveyor()
	c.reset_to_dive_default()
	assert_true(c.has_method("play_card"), "play_card must exist")
	var played = c.play_card(5)
	assert_eq(played, "Propellers")
	assert_eq(c.slot_names(), [
		"Propellers", "TowCable", "Rebreather", "Salvage", "Sonar"
	])


func test_play_slot_3_only_shifts_cards_to_its_left():
	var c = _conveyor()
	c.reset_to_dive_default()
	# [1 Tow, 2 Rebreather, 3 Salvage, 4 Sonar, 5 Propellers]
	c.play_card(3)
	assert_eq(c.slot_names(), [
		"Salvage", "TowCable", "Rebreather", "Sonar", "Propellers"
	])


func test_recycle_slot_5_shifts_without_effect_and_gains_battery():
	var c = _conveyor()
	c.reset_to_dive_default()
	c.batteries = 0
	assert_true(c.has_method("recycle"), "recycle must exist")
	assert_true(c.recycle(5, 3), "recycle from depth > 0 should succeed")
	assert_eq(c.batteries, 1)
	assert_eq(c.slot_names(), [
		"Propellers", "TowCable", "Rebreather", "Salvage", "Sonar"
	])


func test_recycle_illegal_from_slot_1_or_depth_0():
	var c = _conveyor()
	c.reset_to_dive_default()
	c.batteries = 0
	assert_true(c.has_method("recycle"))
	assert_false(c.recycle(1, 5), "slot 1 recycle illegal")
	assert_eq(c.batteries, 0)
	assert_eq(c.slot_names()[0], "TowCable")
	assert_false(c.recycle(5, 0), "depth 0 recycle illegal")
	assert_eq(c.batteries, 0)


func test_effective_strength_slot_plus_batteries_spent_capped():
	var c = _conveyor()
	c.reset_to_dive_default()
	c.batteries = 5
	assert_true(c.has_method("effective_strength"), "effective_strength must exist")
	assert_eq(c.effective_strength(5, 0), 5)
	assert_eq(c.effective_strength(5, 2), 7)
	assert_eq(c.effective_strength(5, 3), 7, "max spend per turn is 2")
	assert_true(c.has_method("try_spend_batteries"))
	assert_true(c.try_spend_batteries(2))
	assert_eq(c.batteries, 3)
	assert_false(c.try_spend_batteries(3), "cannot spend more than 2")
