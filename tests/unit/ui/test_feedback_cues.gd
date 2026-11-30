extends GutTest


func _report(legal: bool = true, outcome: String = TurnResolver.OUTCOME_OK) -> TurnReport:
	var report := TurnReport.new()
	report.legal = legal
	report.outcome = outcome
	report.o2 = 20
	return report


func test_a_refused_play_only_buzzes():
	var report := TurnReport.illegal(TurnReport.REASON_CARD, null)
	assert_eq(FeedbackCues.for_turn(TurnAction.rebreather(2, 0), report, 5), [FeedbackCues.DENIED] as Array[int])


func test_every_legal_play_clacks_the_conveyor():
	var cues := FeedbackCues.for_turn(TurnAction.rebreather(2, 0), _report(), 5)
	assert_true(cues.has(FeedbackCues.SHIFT))


func test_movement_cues_need_the_depth_to_change():
	var moved := _report()
	moved.depth_after_action = 8
	assert_true(FeedbackCues.for_turn(TurnAction.propellers(5, 0, Direction.DOWN, 3), moved, 5).has(FeedbackCues.MOVE))
	var stayed := _report()
	stayed.depth_after_action = 5
	assert_false(FeedbackCues.for_turn(TurnAction.propellers(5, 0, Direction.DOWN, 0), stayed, 5).has(FeedbackCues.MOVE))


func test_a_current_push_has_its_own_cue():
	var pushed := _report()
	pushed.pushed_by_current = -2
	assert_true(FeedbackCues.for_turn(TurnAction.propellers(5, 0, Direction.DOWN, 1), pushed, 5).has(FeedbackCues.CURRENT))


func test_card_specific_cues():
	assert_true(FeedbackCues.for_turn(TurnAction.salvage(3, 0, true), _report(), 5).has(FeedbackCues.GRAB))
	assert_true(FeedbackCues.for_turn(TurnAction.salvage(3, 0, false, 0), _report(), 5).has(FeedbackCues.DROP))
	assert_true(FeedbackCues.for_turn(TurnAction.rebreather(2, 0), _report(), 5).has(FeedbackCues.O2_RESTORE))
	assert_true(FeedbackCues.for_turn(TurnAction.sonar(4, 0), _report(), 5).has(FeedbackCues.SCAN))
	assert_true(FeedbackCues.for_turn(TurnAction.flush(5), _report(), 5).has(FeedbackCues.BATTERY))


func test_gadgets_and_draws_are_announced():
	var action := TurnAction.rebreather(2, 0).using_gadget(Gadgets.REVERSE_GEAR)
	assert_true(FeedbackCues.for_turn(action, _report(), 5).has(FeedbackCues.GADGET))
	var drew := _report()
	drew.gadget_draws.append(Vector2i(1, 1))
	assert_true(FeedbackCues.for_turn(TurnAction.sonar(4, 0), drew, 5).has(FeedbackCues.DRAW))


func test_dive_endings_and_low_oxygen():
	assert_true(FeedbackCues.for_turn(TurnAction.tow_cable(1, 0, 1), _report(true, TurnResolver.OUTCOME_EXTRACTED), 1).has(FeedbackCues.EXTRACT))
	var blackout := FeedbackCues.for_turn(TurnAction.rebreather(2, 0), _report(true, TurnResolver.OUTCOME_BLACKOUT), 5)
	assert_true(blackout.has(FeedbackCues.BLACKOUT))
	assert_false(blackout.has(FeedbackCues.LOW_OXYGEN))
	var low := _report()
	low.o2 = 5
	assert_true(FeedbackCues.for_turn(TurnAction.rebreather(2, 0), low, 5).has(FeedbackCues.LOW_OXYGEN))
	assert_false(FeedbackCues.for_turn(TurnAction.rebreather(2, 0), _report(), 5).has(FeedbackCues.LOW_OXYGEN))


func test_haptic_strength_scales_with_the_moment():
	assert_eq(FeedbackCues.haptic_ms(FeedbackCues.SCAN), 0)
	assert_true(FeedbackCues.haptic_ms(FeedbackCues.SHIFT) > 0)
	assert_true(FeedbackCues.haptic_ms(FeedbackCues.GRAB) > FeedbackCues.haptic_ms(FeedbackCues.SHIFT))
	assert_true(FeedbackCues.haptic_ms(FeedbackCues.BLACKOUT) > FeedbackCues.haptic_ms(FeedbackCues.GRAB))


func test_only_the_slot_five_flush_earns_the_battery_cue():
	assert_true(FeedbackCues.for_turn(TurnAction.flush(5), _report(), 5).has(FeedbackCues.BATTERY))
	for slot in [3, 4]:
		var cues := FeedbackCues.for_turn(TurnAction.flush(slot), _report(), 5)
		assert_false(cues.has(FeedbackCues.BATTERY), "slot %d" % slot)
		assert_true(cues.has(FeedbackCues.SHIFT))
