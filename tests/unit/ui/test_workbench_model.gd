extends GutTest

## What the Salvage Press screen shows, read from the session.


func _session_at_bench(loot: Array, quota: int = 27) -> GameSession:
	var s := GameSession.new(3)
	s.run.state.level = LevelConfig.new(3, quota)
	var relics: Array[Treasure] = []
	for dots in loot:
		relics.append(Treasure.of_dots(dots, Treasure.POINT_RANGES[dots].x))
	s.resolver().set_carried(relics)
	s.resolver().extracted = true
	s.finish_dive_if_over()
	return s


func test_each_relic_is_a_row_with_its_badge_and_points():
	var s := _session_at_bench([2, 5])
	var model := WorkbenchModel.from(s)
	assert_eq(model.rows.size(), 2)
	assert_eq([model.rows[0].dots, model.rows[0].points, model.rows[0].numeral], [2, 4, "II"])
	assert_eq([model.rows[1].dots, model.rows[1].points, model.rows[1].numeral], [5, 18, "V"])
	assert_eq(model.rows[0].badge.shape, TileBadges.MYSTERY_SHAPES[2])
	assert_eq(model.rows[0].choice, Workbench.Choice.UNDECIDED)


func test_the_live_preview_counts_only_banked_points_against_the_quota():
	var s := _session_at_bench([3, 5], 20)
	s.run.state.research_points = 4
	var model := WorkbenchModel.from(s)
	assert_eq([model.current, model.banked, model.projected, model.quota], [4, 0, 4, 20])
	assert_false(model.reaches_quota)
	s.bank_relic(1)
	model = WorkbenchModel.from(s)
	assert_eq([model.banked, model.projected], [18, 22])
	assert_true(model.reaches_quota)
	s.melt_relic(0)
	assert_eq(WorkbenchModel.from(s).banked, 18, "a melted relic adds nothing")


func test_confirm_waits_until_every_relic_is_decided_and_every_melt_picked():
	var s := _session_at_bench([1, 4])
	var model := WorkbenchModel.from(s)
	assert_false(model.can_confirm)
	assert_eq(model.remaining, 2)
	s.bank_relic(0)
	s.melt_relic(1)
	model = WorkbenchModel.from(s)
	assert_false(model.can_confirm)
	assert_eq(model.remaining, 1, "the melted relic still needs a pick")
	s.pick_melt(1, 0)
	model = WorkbenchModel.from(s)
	assert_true(model.can_confirm)
	assert_eq(model.remaining, 0)


func test_melting_shows_that_relics_tray_of_three_and_the_pick():
	var s := _session_at_bench([2, 4])
	assert_eq(WorkbenchModel.from(s).tray.size(), 0, "no tray until something is melted")
	s.melt_relic(1)
	var model := WorkbenchModel.from(s)
	assert_eq(model.focus, 1)
	assert_true(model.tray_better, "a 4-dot relic opens a better tray")
	assert_eq(model.tray.size(), 3)
	for option in model.tray:
		assert_ne(option.title, "")
		assert_ne(option.detail, "")
		assert_false(option.selected)
	s.pick_melt(1, 2)
	model = WorkbenchModel.from(s)
	assert_true(model.tray[2].selected)
	assert_eq(model.rows[1].pick_title, model.tray[2].title)
	assert_false(model.rows[1].needs_pick)


func test_a_common_tray_is_not_marked_better():
	var s := _session_at_bench([1])
	s.melt_relic(0)
	assert_false(WorkbenchModel.from(s).tray_better)


func test_banking_the_focused_relic_closes_its_tray():
	var s := _session_at_bench([3])
	s.melt_relic(0)
	s.bank_relic(0)
	var model := WorkbenchModel.from(s)
	assert_eq(model.focus, -1)
	assert_eq(model.tray.size(), 0)


func test_the_status_line_says_what_is_left_to_do():
	var s := _session_at_bench([1, 2])
	assert_eq(WorkbenchModel.from(s).status, "2 RELICS LEFT TO CHOOSE")
	s.bank_relic(0)
	assert_eq(WorkbenchModel.from(s).status, "1 RELIC LEFT TO CHOOSE")
	s.melt_relic(1)
	assert_eq(WorkbenchModel.from(s).status, "PICK AN OPTION FOR THE MELTED RELIC")
	s.pick_melt(1, 0)
	assert_eq(WorkbenchModel.from(s).status, "READY: CONFIRM")


func test_a_pile_longer_than_the_screen_hides_the_extra_rows():
	var loot: Array = []
	for _i in WorkbenchModel.MAX_ROWS + 3:
		loot.append(1)
	var s := _session_at_bench(loot)
	var model := WorkbenchModel.from(s)
	assert_eq(model.rows.size(), WorkbenchModel.MAX_ROWS)
	assert_eq(model.hidden, 3)
	s.bank_undecided()
	assert_true(WorkbenchModel.from(s).can_confirm, "Bank All also covers the hidden rows")


func test_the_model_is_empty_away_from_the_workbench():
	var s := GameSession.new(3)
	var model := WorkbenchModel.from(s)
	assert_eq(model.rows.size(), 0)
	assert_false(model.can_confirm)


func test_banking_exactly_the_remaining_points_reaches_the_quota():
	var s := _session_at_bench([3], 7)
	s.bank_relic(0)
	var model := WorkbenchModel.from(s)
	assert_eq(model.projected, model.quota)
	assert_true(model.reaches_quota)
