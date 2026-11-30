extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")


func _session() -> GameSession:
	return GameSession.new(7)


func test_the_hud_reads_the_dive_and_run():
	var session := _session()
	session.resolver().depth = 14
	session.resolver().o2 = 18
	session.resolver().set_carried(Factory.weighted(2))
	session.run.state.banked_points = 24
	var hud := HudModel.from(session)
	assert_eq(hud.depth_label(), "D:14")
	assert_eq(hud.dive_label(), "DIVE 1/3")
	assert_eq(hud.score_label(), "★ 24/45")
	assert_eq(hud.o2_label(), "18 O2 (-3/t)")


func test_batteries_and_gadgets_are_listed_for_the_tray():
	var session := _session()
	session.resolver().conveyor.batteries = 3
	session.run.state.hand.add(Gadgets.REVERSE_GEAR)
	var hud := HudModel.from(session)
	assert_eq(hud.batteries, 3)
	assert_eq(hud.battery_label(), "⚡⚡⚡○○")
	assert_eq(hud.gadgets, [Gadgets.REVERSE_GEAR] as Array[String])


func test_carried_loot_is_shown_as_tiers():
	var session := _session()
	session.resolver().set_carried([Treasure.of_tier(2, 8), Treasure.of_tier(4, 22)] as Array[Treasure])
	assert_eq(HudModel.from(session).carried_tiers, [2, 4] as Array[int])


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
	session.resolver().depth = 21
	assert_eq(HudModel.from(session).background, DepthPalette.background(21))
