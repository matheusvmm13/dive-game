extends GutTest

func test_propellers_l1_move_is_strength_minus_weight():
	assert_eq(ActionCards.propellers_move_spaces(5, 2), 3)


func test_propellers_l1_move_never_negative():
	assert_eq(ActionCards.propellers_move_spaces(1, 3), 0)
	assert_eq(ActionCards.propellers_move_spaces(3, 3), 0)


func test_tow_cable_l1_ascend_is_half_strength_rounded_up():
	# GDD §2 Tow Cable L1 column for S = 1..7
	var expected := {1: 1, 2: 1, 3: 2, 4: 2, 5: 3, 6: 3, 7: 4}
	for s in expected:
		assert_eq(ActionCards.tow_cable_ascend_spaces(s), expected[s], "S=%d" % s)


func test_tow_cable_l1_does_not_take_weight_as_input():
	# Load-Rated: heavy hauls climb as fast as empty ones. Compare against
	# Propellers at W=3, where Tow Cable wins for S <= 5.
	for s in range(1, 6):
		assert_true(
			ActionCards.tow_cable_ascend_spaces(s) > ActionCards.propellers_move_spaces(s, 3),
			"S=%d tow beats propellers at W=3" % s)


func test_propellers_l1_matches_gdd_table():
	# GDD §2 L1 columns: W = 0 / 1 / 2 / 3
	var table := {
		1: [1, 0, 0, 0],
		2: [2, 1, 0, 0],
		3: [3, 2, 1, 0],
		4: [4, 3, 2, 1],
		5: [5, 4, 3, 2],
		6: [6, 5, 4, 3],
		7: [7, 6, 5, 4],
	}
	for s in table:
		for w in 4:
			assert_eq(ActionCards.propellers_move_spaces(s, w), table[s][w],
				"S=%d W=%d" % [s, w])
