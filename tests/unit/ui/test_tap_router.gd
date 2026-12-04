extends GutTest

const PROPS := ConveyorState.ID_PROPELLERS
const TUTORIAL_PATH := "user://test_router_progress.cfg"


func _session() -> GameSession:
	return GameSession.new(3)


func _first_descent(session: GameSession, depth: int) -> void:
	session.planner.tap_card(5)
	var d: TurnPlanner.Destination = session.planner.destinations().filter(func(x): return x.depth == depth)[0]
	session.tap_destination(d)


func test_tapping_a_highlighted_row_previews_it_and_a_second_tap_moves_there():
	var s := _session()
	s.planner.tap_card(5)
	assert_null(TapRouter.trench_tap(s, 1))
	assert_eq(s.resolver().depth, 0, "the first tap is only a preview")
	assert_true(s.planner.is_confirmable())
	var report := TapRouter.trench_tap(s, 1)
	assert_true(report.legal)
	assert_eq(s.resolver().depth, 1)


func test_tapping_another_tile_moves_the_preview_instead_of_committing():
	var s := _session()
	s.planner.tap_card(5)
	TapRouter.trench_tap(s, 1)
	assert_null(TapRouter.trench_tap(s, 2))
	assert_eq(s.resolver().depth, 0)
	assert_eq(s.planner.focus.depth, 2)


func test_tapping_the_submarine_row_heads_home():
	var s := _session()
	_first_descent(s, 1)
	var slot := s.resolver().conveyor.slots.find(PROPS) + 1
	s.planner.tap_card(slot)
	TapRouter.trench_tap(s, 0)
	TapRouter.trench_tap(s, 0)
	assert_eq(s.screen, GameSession.SCREEN_INTERMISSION)


func test_tapping_empty_water_cancels_the_selection():
	var s := _session()
	s.planner.tap_card(5)
	assert_null(TapRouter.trench_tap(s, 40))
	assert_false(s.planner.has_selection())
	assert_eq(s.resolver().depth, 0)


func test_a_tile_gadget_takes_the_tapped_tile():
	var s := _session()
	s.run.state.hand.add(Tools.HYDRO_ANCHOR)
	s.planner.toggle_tool(Tools.HYDRO_ANCHOR)
	TapRouter.trench_tap(s, 3)
	assert_eq(s.planner.tool_tile, 3)


func _at_bench(loot: Array = [2, 4]) -> GameSession:
	var s := _session()
	s.run.state.level = StratumConfig.new(3, 99)
	var relics: Array[Treasure] = []
	for dots in loot:
		relics.append(Treasure.of_dots(dots, Treasure.points_for(dots).x))
	s.resolver().set_carried(relics)
	s.resolver().extracted = true
	s.finish_dive_if_over()
	return s


func after_all() -> void:
	DirAccess.remove_absolute(TUTORIAL_PATH)


func _tutorial() -> GameSession:
	DirAccess.remove_absolute(TUTORIAL_PATH)
	var s := GameSession.new(1, TutorialProgress.new(TUTORIAL_PATH))
	s.start_tutorial()
	return s


func test_a_single_lane_row_ignores_which_side_was_tapped():
	var s := _session()
	s.planner.tap_card(5)
	TapRouter.trench_tap(s, 1, TrenchLayout.RIGHT)
	var report := TapRouter.trench_tap(s, 1, TrenchLayout.LEFT)
	assert_true(report.legal, "either side previews and then commits the same tile")


func test_the_mode_button_only_shows_for_salvage():
	var s := _session()
	assert_eq(TapRouter.mode_label(s), "")
	var salvage := s.resolver().conveyor.slots.find(ConveyorState.ID_SALVAGE) + 1
	s.planner.tap_card(salvage)
	assert_eq(TapRouter.mode_label(s), "PICK UP")
	TapRouter.tray_tap(s, TapRouter.BTN_MODE, 0)
	assert_true(s.planner.salvage_drop)
	assert_eq(TapRouter.mode_label(s), "DROP (tap loot)")
	s.planner.tap_flush()
	assert_eq(TapRouter.mode_label(s), "")


func test_the_tray_buttons_pick_a_tool_and_toggle_a_power_cell_spend():
	var s := _session()
	s.run.state.hand.add(Tools.REVERSE_GEAR)
	s.resolver().conveyor.power_cells = 2
	TapRouter.tray_tap(s, TapRouter.BTN_GADGET, 0)
	assert_eq(s.planner.tool_id, Tools.REVERSE_GEAR)
	TapRouter.tray_tap(s, TapRouter.BTN_POWER_CELL, 2)
	assert_eq(s.planner.power_cells, 2)
	TapRouter.tray_tap(s, TapRouter.BTN_POWER_CELL, 2)
	assert_eq(s.planner.power_cells, 0, "tapping the active spend turns it off")


func test_tapping_a_backpack_bubble_names_that_treasure_for_the_gadget():
	var s := _session()
	var loot: Array[Treasure] = [Treasure.of_dots(1, 2), Treasure.of_dots(3, 8)]
	s.resolver().set_carried(loot)
	s.run.state.hand.add(Tools.BALLAST_BALLOON)
	s.planner.toggle_tool(Tools.BALLAST_BALLOON)
	TapRouter.loot_tap(s, 1)
	assert_eq(s.planner.tool_treasure, 1)


func test_a_stack_bubble_names_the_first_treasure_of_the_stack():
	var s := _session()
	var loot: Array[Treasure] = [Treasure.of_dots(1, 2), Treasure.of_dots(3, 8), Treasure.of_dots(2, 5)]
	loot[1].stacked = true
	loot[2].stacked = true
	s.resolver().set_carried(loot)
	s.run.state.hand.add(Tools.BALLAST_BALLOON)
	s.planner.toggle_tool(Tools.BALLAST_BALLOON)
	TapRouter.loot_tap(s, 1)
	assert_eq(s.planner.tool_treasure, 1)


func test_tapping_the_right_tile_of_a_fork_row_takes_that_lane():
	var s := _tutorial_at(3)
	s.tutorial.skip()
	s.planner.tap_card(5)
	assert_null(TapRouter.trench_tap(s, 2, TrenchLayout.RIGHT))
	assert_eq(s.run.trench.forks()[0].chosen, 0, "previewing does not switch lanes")
	var report := TapRouter.trench_tap(s, 2, TrenchLayout.RIGHT)
	assert_true(report.legal, report.reason)
	assert_eq(s.run.trench.forks()[0].chosen, 1)
	assert_eq(s.resolver().depth, 2)


func _tutorial_at(level_number: int) -> GameSession:
	DirAccess.remove_absolute(TUTORIAL_PATH)
	var s := GameSession.new(1, TutorialProgress.new(TUTORIAL_PATH))
	s.start_tutorial(level_number)
	return s
