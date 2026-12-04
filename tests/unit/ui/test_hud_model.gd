extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")


func _session() -> GameSession:
	return GameSession.new(7)


func test_a_stratum_run_names_the_stratum_quota_and_advances():
	var session := GameSession.new(7)
	session.start_stratum_run(7)
	var hud := HudModel.from(session)
	assert_eq(hud.stratum_line(), "Shallows - 3 dives - quota 27")
	assert_eq(session.result_label(), "NEW LEVEL >>")
	session.run.phase = RunLoop.Phase.WON
	session.run.state.archive_points = session.run.state.level.quota
	assert_eq(session.result_label(), "NEXT STRATUM >>")
	session.new_run()
	assert_eq(session.run.state.stratum_index, 2)
	assert_eq(session.run.state.level.stratum_name, "Streets")
	assert_eq(session.run.state.level.depth, 14)
	assert_eq(session.run.state.level.quota, 32)
	assert_eq(session.screen, GameSession.SCREEN_DIVING)
	assert_eq(HudModel.from(session).stratum_line(), "Streets - 3 dives - quota 32")
	session.run.run_over = true
	session.run.phase = RunLoop.Phase.LOST
	assert_eq(session.result_label(), "NEW RUN >>")
	session.new_run()
	assert_eq(session.seed_value, 8)
	assert_eq(session.run.state.stratum_index, 1)
	assert_false(session.run.run_over)


func test_the_hud_reads_the_dive_and_run():
	var session := _session()
	session.resolver().depth = 9
	session.resolver().o2 = 18
	session.resolver().set_carried(Factory.loot(2))
	session.run.state.archive_points = 24
	var hud := HudModel.from(session)
	assert_eq(hud.depth_label(), "D:9")
	assert_eq(hud.dive_label(), "DIVE 1/%d" % session.run.state.level.dives)
	assert_eq(hud.score_label(), "24/%d AP" % session.run.state.level.quota)
	assert_eq(hud.o2_label(), "18/25 O2 (-3/t)")


func test_batteries_and_gadgets_are_listed_for_the_tray():
	var session := _session()
	session.resolver().conveyor.power_cells = 3
	session.run.state.hand.add(Tools.REVERSE_GEAR)
	var hud := HudModel.from(session)
	assert_eq(hud.power_cells, 3)
	assert_eq(hud.max_power_cells, 3)
	assert_eq(hud.tools, [Tools.REVERSE_GEAR] as Array[String])


func test_the_backpack_is_drawn_one_bubble_per_slot():
	var session := _session()
	var loot: Array[Treasure] = [Treasure.of_dots(2, 5), Treasure.of_dots(4, 13)]
	session.resolver().set_carried(loot)
	var hud := HudModel.from(session)
	assert_eq(hud.bubbles.size(), 2)
	assert_eq([hud.bubbles[0].dots, hud.bubbles[1].dots], [2, 4])
	assert_eq(hud.backpack_label(), "PACK 2/3")


func test_a_ruin_stack_is_one_bubble_naming_its_first_treasure():
	var session := _session()
	var loot: Array[Treasure] = [Treasure.of_dots(1, 2), Treasure.of_dots(2, 5), Treasure.of_dots(5, 20), Treasure.of_dots(3, 8)]
	for i in 3:
		loot[i + 1].stacked = true
	session.resolver().set_carried(loot)
	var hud := HudModel.from(session)
	assert_eq(hud.bubbles.size(), 2)
	var stack := hud.bubbles[1]
	assert_true(stack.is_stack)
	assert_eq([stack.count, stack.dots, stack.carried_index], [3, 5, 1])
	assert_eq(hud.backpack_label(), "PACK 2/3")


func test_oxygen_alert_follows_the_gauge():
	var session := _session()
	session.resolver().o2 = 9
	assert_eq(HudModel.from(session).oxygen_level, OxygenAlert.NORMAL)
	session.resolver().o2 = 4
	var hud := HudModel.from(session)
	assert_eq(hud.oxygen_level, OxygenAlert.CRITICAL)
	assert_true(hud.vignette > 0.0)


func test_the_depth_background_comes_from_the_palette():
	var session := _session()
	session.resolver().depth = 12
	assert_eq(HudModel.from(session).background, DepthPalette.background(12))


func test_the_hud_lists_the_drain_the_next_turn_will_take_and_the_dive_pips():
	var session := _session()
	session.resolver().set_carried(Factory.loot(2))
	var hud := HudModel.from(session)
	assert_eq(hud.drain, 3)
	assert_eq(hud.drain_label(), "-3 O2/TURN")
	assert_eq(hud.dives_left, session.run.dives_left())


func test_short_tutorial_belt_hides_battery_and_gadget_ui_until_unlocked():
	var session := _session()
	session.start_tutorial(1)
	var hud := HudModel.from(session)
	assert_false(hud.show_power_cells, "no Slot 5 and no Power Cells on lesson 1 dive 1")
	assert_false(hud.show_tools, "no tools on lesson 1 dive 1")

	session.run.state.hand.add(Tools.SPARE_TANK)
	assert_true(HudModel.from(session).show_tools, "gaining a tool shows the tool tray")

	session.resolver().conveyor.power_cells = 1
	assert_true(HudModel.from(session).show_power_cells, "holding a Power Cell shows the Power Cell UI")


func test_full_five_card_belt_shows_battery_and_gadget_ui():
	var session := _session()
	var hud := HudModel.from(session)
	assert_true(hud.show_power_cells)
	assert_true(hud.show_tools)



func test_req_relic_003_hud_shows_drain_per_turn():
	var session := _session()
	assert_eq(HudModel.from(session).drain_label(), "-1 O2/TURN")
	session.resolver().set_carried(Factory.loot(1))
	assert_eq(HudModel.from(session).drain_label(), "-2 O2/TURN")
	session.resolver().set_carried(Factory.loot(3))
	assert_eq(HudModel.from(session).drain_label(), "-4 O2/TURN")
