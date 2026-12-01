extends GutTest

## The Brass Ledger Gauge's numbers: gold (banked), ghost (carried or pending), pace
## ticks, dive pips and the warnings. Scene-free, so every state is testable.


func _session(dives: int = 3, quota: int = 27) -> GameSession:
	var s := GameSession.new(3)
	s.run.state.level = LevelConfig.new(dives, quota)
	return s


func _carry(s: GameSession, relics: Array) -> void:
	var loot: Array[Treasure] = []
	for entry in relics:
		var treasure := Treasure.of_dots(entry.x, entry.y)
		treasure.known = entry.z == 1
		loot.append(treasure)
	s.resolver().set_carried(loot)


# --- the ghost over the carried backpack ----------------------------------------------------

func test_an_empty_pack_has_no_ghost():
	var model := LedgerModel.for_dive(_session())
	assert_eq([model.banked, model.quota], [0, 27])
	assert_false(model.has_ghost)
	assert_eq([model.ghost_known, model.ghost_min, model.ghost_max, model.unknown_count], [0, 0, 0, 0])
	assert_eq(model.label, "0/27")


func test_known_relics_add_their_exact_points():
	var s := _session()
	s.run.state.research_points = 6
	_carry(s, [Vector3i(3, 8, 1), Vector3i(4, 13, 1)])
	var model := LedgerModel.for_dive(s)
	assert_eq([model.banked, model.ghost_known, model.ghost_min, model.ghost_max], [6, 21, 21, 21])
	assert_eq(model.unknown_count, 0)
	assert_true(model.has_ghost)
	assert_false(model.ghost_is_range)
	assert_eq(model.label, "6+21/27")


func test_unknown_relics_show_the_point_range_of_their_tier():
	var s := _session()
	_carry(s, [Vector3i(3, 8, 0)])
	var model := LedgerModel.for_dive(s)
	assert_eq([model.ghost_known, model.ghost_min, model.ghost_max], [0, 7, 10])
	assert_eq(model.unknown_count, 1)
	assert_true(model.ghost_is_range)
	assert_eq(model.label, "0/?/27")


func test_a_mixed_pack_adds_exact_points_to_the_range_of_the_rest():
	var s := _session()
	s.run.state.research_points = 4
	_carry(s, [Vector3i(2, 5, 1), Vector3i(1, 2, 0), Vector3i(5, 20, 0)])
	var model := LedgerModel.for_dive(s)
	assert_eq(model.ghost_known, 5)
	assert_eq(model.ghost_min, 5 + 2 + 18)
	assert_eq(model.ghost_max, 5 + 3 + 24)
	assert_eq(model.unknown_count, 2)
	assert_eq(model.label, "4+5/?/27")


func test_the_range_ignores_the_stored_points_of_an_unknown_relic():
	var s := _session()
	_carry(s, [Vector3i(2, 5, 0)])
	var model := LedgerModel.for_dive(s)
	assert_eq([model.ghost_min, model.ghost_max], [4, 6], "the player cannot know it is a 5")


func test_a_ruin_stack_in_the_pack_is_exact():
	var s := _session()
	s.run.state.level = LevelConfig.new(3, 99)
	var loot: Array[Treasure] = [Treasure.of_dots(2, 5), Treasure.of_dots(4, 13)]
	s.run.trench.deposit_ruin_stack(loot)
	var dive := s.resolver()
	dive.depth = s.run.trench.length()
	SalvageCard.play_pickup(dive, 4)
	var model := LedgerModel.for_dive(s)
	assert_gte(model.ghost_known, 18, "the bottom tile's own relic joined the stack")
	assert_eq(model.unknown_count, 0)
	assert_eq(model.ghost_min, model.ghost_max)


# --- pace ticks, pips, warnings ---------------------------------------------------------------

func test_pace_ticks_split_the_quota_equally_per_dive():
	assert_eq(LedgerModel.pace_ticks_for(27, 3), [9, 18] as Array[int])
	assert_eq(LedgerModel.pace_ticks_for(20, 2), [10] as Array[int])
	assert_eq(LedgerModel.pace_ticks_for(44, 4), [11, 22, 33] as Array[int])
	assert_eq(LedgerModel.pace_ticks_for(32, 3), [11, 22] as Array[int], "a fraction rounds up, as the bot's pace does")
	assert_eq(LedgerModel.pace_ticks_for(10, 1), [] as Array[int])


func test_the_model_carries_the_levels_pace_ticks():
	assert_eq(LedgerModel.for_dive(_session(4, 44)).pace_ticks, [11, 22, 33] as Array[int])


func test_pips_mark_used_current_and_remaining_dives_while_diving():
	var s := _session(3, 27)
	assert_eq(LedgerModel.for_dive(s).pips, [LedgerModel.Pip.CURRENT, LedgerModel.Pip.LEFT, LedgerModel.Pip.LEFT] as Array[int])
	s.resolver().set_carried([] as Array[Treasure])
	s.resolver().blacked_out = true
	s.finish_dive_if_over()
	s.continue_from_intermission()
	assert_eq(LedgerModel.for_dive(s).pips, [LedgerModel.Pip.USED, LedgerModel.Pip.CURRENT, LedgerModel.Pip.LEFT] as Array[int])


func test_pips_between_dives_count_the_finished_dive_as_used():
	var s := _session(3, 99)
	s.resolver().blacked_out = true
	s.finish_dive_if_over()
	assert_eq(LedgerModel.for_level(s).pips, [LedgerModel.Pip.USED, LedgerModel.Pip.LEFT, LedgerModel.Pip.LEFT] as Array[int])


func test_the_last_dive_warns_while_the_bar_cannot_fill_from_what_is_banked_and_certain():
	var s := _session(1, 27)
	assert_true(LedgerModel.for_dive(s).last_dive_warning)
	s.run.state.research_points = 10
	_carry(s, [Vector3i(4, 13, 1)])
	assert_true(LedgerModel.for_dive(s).last_dive_warning, "10 + 13 is short of 27")
	_carry(s, [Vector3i(5, 20, 1)])
	assert_false(LedgerModel.for_dive(s).last_dive_warning, "10 + 20 reaches 27 once banked")


func test_unknown_relics_count_at_their_minimum_for_the_warning():
	var s := _session(1, 27)
	s.run.state.research_points = 10
	_carry(s, [Vector3i(5, 20, 0)])
	assert_false(LedgerModel.for_dive(s).last_dive_warning, "10 + 18 at the least is 28")
	_carry(s, [Vector3i(4, 13, 0)])
	assert_true(LedgerModel.for_dive(s).last_dive_warning, "10 + 12 at the least is 22, short of 27")


func test_earlier_dives_never_warn():
	var s := _session(3, 27)
	assert_false(LedgerModel.for_dive(s).last_dive_warning)


# --- the press and the level screens ----------------------------------------------------------

func test_the_press_shows_gold_and_the_pending_banks_as_an_exact_ghost():
	var s := _session(3, 27)
	s.run.state.research_points = 6
	var loot: Array[Treasure] = [Treasure.of_dots(3, 8), Treasure.of_dots(4, 13), Treasure.of_dots(1, 3)]
	s.resolver().set_carried(loot)
	s.resolver().extracted = true
	s.finish_dive_if_over()
	s.bank_relic(1)
	s.melt_relic(0)
	var model := LedgerModel.for_press(s)
	assert_eq([model.banked, model.ghost_known, model.unknown_count], [6, 13, 0])
	assert_eq(model.label, "6+13/27")
	assert_eq(model.pips[0], LedgerModel.Pip.USED, "the dive that surfaced is finished")


func test_the_press_ghost_never_includes_melted_relics():
	var s := _session(3, 27)
	var loot: Array[Treasure] = [Treasure.of_dots(3, 8)]
	s.resolver().set_carried(loot)
	s.resolver().extracted = true
	s.finish_dive_if_over()
	s.melt_relic(0)
	assert_false(LedgerModel.for_press(s).has_ghost)


func test_level_screens_show_gold_only():
	var s := _session(3, 27)
	s.run.state.research_points = 12
	var model := LedgerModel.for_level(s)
	assert_eq([model.banked, model.has_ghost, model.last_dive_warning], [12, false, false])
	assert_eq(model.label, "12/27")


func test_the_stamp_is_set_only_when_the_last_confirm_crossed_the_quota():
	var s := _session(3, 10)
	var loot: Array[Treasure] = [Treasure.of_dots(3, 8)]
	s.resolver().set_carried(loot)
	s.resolver().extracted = true
	s.finish_dive_if_over()
	s.bank_relic(0)
	s.confirm_workbench()
	assert_eq(s.screen, GameSession.SCREEN_DIVING, "8 of 10 does not cross")
	assert_false(LedgerModel.for_dive(s).quota_met_stamp)
	var more: Array[Treasure] = [Treasure.of_dots(2, 4)]
	s.resolver().set_carried(more)
	s.resolver().extracted = true
	s.finish_dive_if_over()
	s.bank_relic(0)
	s.confirm_workbench()
	assert_eq(s.screen, GameSession.SCREEN_RESULT)
	assert_true(LedgerModel.for_level(s).quota_met_stamp, "8 + 4 crossed 10")


func test_a_lost_level_has_no_stamp():
	var s := _session(1, 50)
	s.resolver().blacked_out = true
	s.finish_dive_if_over()
	assert_false(LedgerModel.for_level(s).quota_met_stamp)


func test_a_fresh_level_clears_the_stamp():
	var s := _session(1, 5)
	var loot: Array[Treasure] = [Treasure.of_dots(3, 8)]
	s.resolver().set_carried(loot)
	s.resolver().extracted = true
	s.finish_dive_if_over()
	s.bank_relic(0)
	s.confirm_workbench()
	assert_true(LedgerModel.for_level(s).quota_met_stamp)
	s.new_run()
	assert_false(LedgerModel.for_dive(s).quota_met_stamp)


func test_the_gauge_fill_shares_clamp_to_the_tube():
	var s := _session(3, 10)
	s.run.state.research_points = 4
	_carry(s, [Vector3i(5, 20, 1)])
	var model := LedgerModel.for_dive(s)
	assert_almost_eq(model.gold_share(), 0.4, 0.001)
	assert_almost_eq(model.ghost_share(), 1.0, 0.001, "gold plus ghost stops at the end of the tube")
	assert_almost_eq(model.min_share(), 1.0, 0.001)


# --- drawing through a slam --------------------------------------------------------------------

func test_without_a_slam_the_gold_is_what_is_banked():
	var s := _session(3, 20)
	s.run.state.research_points = 7
	var model := LedgerModel.for_level(s)
	assert_eq(model.gold_points(), 7.0)
	assert_eq(model.snap_flash, 0.0)


func test_a_slam_frame_replaces_the_gold_and_carries_its_flash():
	var s := _session(3, 20)
	s.run.state.research_points = 12
	var snap := LedgerSnap.new()
	snap.begin(4, 12, false)
	var model := LedgerModel.for_level(s).with_snap(snap.frame(0.0))
	assert_eq(model.gold_points(), 4.0)
	assert_gt(model.snap_flash, 0.0)
	assert_almost_eq(model.gold_share(), 0.2, 0.001)
	model = LedgerModel.for_level(s).with_snap(snap.frame(1.0))
	assert_eq(model.gold_points(), 12.0)


func test_the_stamp_alpha_follows_the_slam_and_needs_the_crossing():
	var s := _session(1, 5)
	var loot: Array[Treasure] = [Treasure.of_dots(3, 8)]
	s.resolver().set_carried(loot)
	s.resolver().extracted = true
	s.finish_dive_if_over()
	s.bank_relic(0)
	s.confirm_workbench()
	assert_eq(LedgerModel.for_level(s).stamp_alpha(), 1.0, "no slam on screen: the stamp simply sits there")
	var early := LedgerModel.for_level(s).with_snap(s.ledger_snap.frame(0.0))
	assert_eq(early.stamp_alpha(), 0.0, "it lands after the slam")
	var late := LedgerModel.for_level(s).with_snap(s.ledger_snap.frame(2.0))
	assert_eq(late.stamp_alpha(), 1.0)
	var plain := _session(3, 20)
	assert_eq(LedgerModel.for_dive(plain).with_snap(plain.ledger_snap.frame(2.0)).stamp_alpha(), 0.0)


func test_an_idle_snap_never_overrides_the_banked_gold():
	var s := _session(3, 27)
	s.run.state.research_points = 6
	var model := LedgerModel.for_dive(s).with_snap(s.ledger_snap.frame(10.0))
	assert_eq(model.gold_points(), 6.0, "a fresh level's still snap holds 0 but 6 are banked")
	assert_eq(model.snap_flash, 0.0)
	model = LedgerModel.for_dive(s).with_snap(s.ledger_snap.frame(0.0))
	assert_eq(model.gold_points(), 6.0)


func test_the_warning_clears_exactly_when_the_certain_total_meets_the_quota():
	var s := _session(1, 27)
	s.run.state.research_points = 10
	_carry(s, [Vector3i(5, 17, 1)])
	assert_false(LedgerModel.for_dive(s).last_dive_warning, "10 + 17 is exactly 27")
	_carry(s, [Vector3i(5, 16, 1)])
	assert_true(LedgerModel.for_dive(s).last_dive_warning, "one point short still warns")
