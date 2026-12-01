extends GutTest


func _session() -> GameSession:
	var s := GameSession.new(7)
	s.brief.enabled = false
	s.brief.dismiss()
	return s


func _model(s: GameSession, report: TurnReport = null) -> SideChromeModel:
	var hud := HudModel.from(s)
	var bar := O2BarModel.from(hud.o2, hud.max_o2, report if report != null else TurnReport.illegal("", null))
	return SideChromeModel.from(hud, bar, LedgerModel.for_dive(s))


func test_the_left_rail_reads_dive_oxygen_and_backpack_from_the_hud():
	var s := _session()
	var hud := HudModel.from(s)
	var model := _model(s)
	assert_eq(model.dive_text, "%d/%d" % [hud.dive, hud.dives])
	assert_eq(model.o2_text, "%d" % hud.o2)
	assert_eq(model.o2_cells, hud.max_o2)
	assert_eq(model.o2_filled, hud.o2)
	assert_eq(model.drain_text, "-%d" % hud.drain)
	assert_eq(model.backpack_text, "0/3")


func test_the_backpack_text_counts_used_slots():
	var s := _session()
	var loot: Array[Treasure] = [Treasure.of_dots(1, 2), Treasure.of_dots(3, 8)]
	s.resolver().set_carried(loot)
	assert_eq(_model(s).backpack_text, "2/3")


func test_the_right_rail_shows_banked_gold_over_the_quota():
	var s := _session()
	s.run.state.research_points = 9
	var model := _model(s)
	assert_eq(model.ledger_current, "9")
	assert_eq(model.ledger_target, "%d" % s.run.state.level.quota)
	assert_false(model.ledger_unknown)


func test_known_carried_points_ride_beside_the_gold_and_unknown_ones_raise_the_question_mark():
	var s := _session()
	var known := Treasure.of_dots(2, 4)
	known.known = true
	var hidden := Treasure.of_dots(3, 8)
	var loot: Array[Treasure] = [known, hidden]
	s.resolver().set_carried(loot)
	s.run.state.research_points = 5
	var model := _model(s)
	assert_eq(model.ledger_current, "5+4")
	assert_true(model.ledger_unknown)


func test_previewing_a_turn_shows_the_oxygen_it_would_leave():
	var s := _session()
	s.planner.tap_card(3)
	var report := s.planner.preview()
	if report == null or not report.legal:
		report = TurnReport.illegal("", null)
	var model := _model(s, report)
	var hud := HudModel.from(s)
	if report.legal:
		assert_eq(model.o2_text, "%d" % maxi(report.o2, 0))
		assert_eq(model.o2_filled, maxi(report.o2, 0))
		assert_eq(model.o2_preview_cells, hud.o2 - maxi(report.o2, 0))
	else:
		assert_eq(model.o2_preview_cells, 0)


func test_there_is_no_hud_text_beyond_figures():
	var model := _model(_session())
	for text in [model.dive_text, model.o2_text, model.drain_text, model.backpack_text, model.ledger_current, model.ledger_target]:
		assert_lte(text.length(), 5, "'%s' is a short figure" % text)
		for i in text.length():
			assert_false(text[i] >= "A" and text[i] <= "Z", "'%s' carries no words" % text)
