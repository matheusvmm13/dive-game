extends GutTest

## The slam when a Salvage Press Confirm banks points: the gold jumps from the old
## total to the new one with a flash and a light shake, and a QUOTA MET stamp lands
## only when that confirm crossed the line. Pure functions of the age, so no scene.


func _snap(from: int = 6, to: int = 19, crossed: bool = false) -> LedgerSnap:
	var snap := LedgerSnap.new()
	snap.begin(from, to, crossed)
	return snap


func test_a_snap_starts_on_the_old_total_and_ends_on_the_new_one():
	var snap := _snap(6, 19)
	assert_almost_eq(snap.frame(0.0).points, 6.0, 0.001)
	assert_almost_eq(snap.frame(LedgerSnap.SLAM_TIME).points, 19.0, 0.001)
	assert_almost_eq(snap.frame(5.0).points, 19.0, 0.001)


func test_the_gold_rises_monotonically_during_the_slam():
	var snap := _snap(0, 20)
	var last := -1.0
	for i in 11:
		var points := snap.frame(LedgerSnap.SLAM_TIME * i / 10.0).points
		assert_gte(points, last)
		last = points
	assert_gt(snap.frame(LedgerSnap.SLAM_TIME / 2.0).points, 0.0)
	assert_lt(snap.frame(LedgerSnap.SLAM_TIME / 2.0).points, 20.0)


func test_the_flash_fades_out_and_the_shake_dies_away():
	var snap := _snap()
	assert_gt(snap.frame(0.0).flash, 0.5)
	assert_eq(snap.frame(LedgerSnap.FLASH_TIME).flash, 0.0)
	assert_eq(snap.frame(LedgerSnap.SHAKE_TIME).shake, Vector2.ZERO)
	var moved := false
	for i in 8:
		if snap.frame(i * 0.02).shake != Vector2.ZERO:
			moved = true
		assert_lte(snap.frame(i * 0.02).shake.length(), LedgerSnap.SHAKE_PIXELS * 1.5)
	assert_true(moved, "the screen really moves at first")


func test_a_snap_that_banks_nothing_is_still_and_silent():
	var snap := _snap(8, 8)
	for age in [0.0, 0.1, 0.3]:
		var frame := snap.frame(age)
		assert_eq([frame.points, frame.flash, frame.shake, frame.stamp], [8.0, 0.0, Vector2.ZERO, 0.0])


func test_the_stamp_lands_after_the_slam_only_when_the_quota_was_crossed():
	var crossed := _snap(8, 27, true)
	assert_eq(crossed.frame(0.0).stamp, 0.0)
	assert_eq(crossed.frame(LedgerSnap.SLAM_TIME).stamp, 0.0)
	assert_almost_eq(crossed.frame(LedgerSnap.SLAM_TIME + LedgerSnap.STAMP_TIME).stamp, 1.0, 0.001)
	assert_eq(crossed.frame(9.0).stamp, 1.0, "it stays on the bar")
	assert_eq(_snap(8, 20, false).frame(9.0).stamp, 0.0)


func test_every_begin_bumps_the_serial_so_screens_know_to_restart_the_clock():
	var snap := LedgerSnap.new()
	var first := snap.serial
	snap.begin(0, 5, false)
	assert_eq(snap.serial, first + 1)
	snap.begin(5, 9, false)
	assert_eq(snap.serial, first + 2)


func test_a_reset_is_a_still_snap_at_the_given_total():
	var snap := _snap(6, 19, true)
	snap.reset(3)
	assert_false(snap.crossed)
	assert_eq(snap.frame(0.0).points, 3.0)
	assert_eq(snap.frame(0.0).flash, 0.0)


# --- how the session starts a snap ------------------------------------------------------------

func _surface(s: GameSession, relics: Array[Treasure]) -> void:
	s.resolver().set_carried(relics)
	s.resolver().extracted = true
	s.finish_dive_if_over()


func test_confirming_banked_points_starts_a_snap_from_the_old_total():
	var s := GameSession.new(3)
	s.run.state.level = StratumConfig.new(3, 99)
	s.run.state.archive_points = 4
	_surface(s, [Treasure.of_dots(3, 8), Treasure.of_dots(2, 5)] as Array[Treasure])
	var serial := s.ledger_snap.serial
	s.bank_relic(0)
	s.melt_relic(1)
	s.pick_melt(1, 0)
	s.confirm_workbench()
	assert_eq(s.ledger_snap.serial, serial + 1)
	assert_eq([s.ledger_snap.from_points, s.ledger_snap.to_points, s.ledger_snap.crossed], [4, 12, false])


func test_a_melt_only_confirm_starts_no_snap():
	var s := GameSession.new(3)
	s.run.state.level = StratumConfig.new(3, 99)
	_surface(s, [Treasure.of_dots(1, 2)] as Array[Treasure])
	var serial := s.ledger_snap.serial
	s.melt_relic(0)
	s.pick_melt(0, 0)
	s.confirm_workbench()
	assert_eq(s.ledger_snap.serial, serial, "melted haul does not enter gold")


func test_the_snap_records_whether_the_confirm_crossed_the_quota():
	var s := GameSession.new(3)
	s.run.state.level = StratumConfig.new(3, 10)
	s.run.state.archive_points = 4
	_surface(s, [Treasure.of_dots(3, 8)] as Array[Treasure])
	s.bank_relic(0)
	s.confirm_workbench()
	assert_true(s.ledger_snap.crossed)
	assert_eq(s.screen, GameSession.SCREEN_RESULT)


func test_exactly_meeting_the_quota_counts_as_crossing_and_already_being_over_does_not_apply():
	var s := GameSession.new(3)
	s.run.state.level = StratumConfig.new(3, 8)
	_surface(s, [Treasure.of_dots(3, 8)] as Array[Treasure])
	s.bank_relic(0)
	s.confirm_workbench()
	assert_true(s.ledger_snap.crossed)


func test_a_new_level_resets_the_snap():
	var s := GameSession.new(3)
	s.run.state.level = StratumConfig.new(1, 5)
	_surface(s, [Treasure.of_dots(3, 8)] as Array[Treasure])
	s.bank_relic(0)
	s.confirm_workbench()
	s.new_run()
	assert_false(s.ledger_snap.crossed)
	assert_eq(s.ledger_snap.frame(0.0).points, 0.0)


func test_a_frame_is_active_only_while_a_moving_snap_plays():
	var snap := _snap(6, 19)
	assert_true(snap.frame(0.0).active)
	assert_true(snap.frame(0.2).active)
	assert_false(snap.frame(LedgerSnap.ACTIVE_TIME).active)
	assert_false(_snap(8, 8).frame(0.0).active, "banking nothing never plays")
	var reset := LedgerSnap.new()
	reset.reset(0)
	assert_false(reset.frame(0.0).active)


func test_the_active_time_covers_the_flash_and_the_stamp():
	assert_gte(LedgerSnap.ACTIVE_TIME, LedgerSnap.FLASH_TIME)
	assert_gte(LedgerSnap.ACTIVE_TIME, LedgerSnap.SLAM_TIME + LedgerSnap.STAMP_TIME)
