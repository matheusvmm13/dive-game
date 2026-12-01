extends GutTest


func _session() -> GameSession:
	var s := GameSession.new(7)
	s.brief.enabled = false
	s.brief.dismiss()
	return s


func test_the_left_panel_uses_the_hud_ledger_numbers():
	var s := _session()
	s.run.state.research_points = 9
	var panel := LedgerPanelModel.from(s)
	var hud := HudModel.from(s)
	var gauge := LedgerModel.for_dive(s)
	assert_eq(panel.ledger.banked, hud.research_points)
	assert_eq(panel.ledger.quota, hud.quota)
	assert_eq(panel.ledger.label, gauge.label)
	assert_eq(panel.ledger.pips, gauge.pips)
	assert_eq(panel.dive_label, "DIVE %d/%d" % [hud.dive, hud.dives])
	assert_eq(panel.quota_label, "QUOTA %d RP" % hud.quota)
	assert_eq(panel.banked_label, "9/%d RP" % hud.quota)


func test_an_empty_pack_has_no_rows_and_says_so():
	var panel := LedgerPanelModel.from(_session())
	assert_eq(panel.relics.size(), 0)
	assert_eq(panel.total_label, "PACK EMPTY")


func test_known_relics_show_exact_points_and_unknown_ones_a_range():
	var s := _session()
	var known := Treasure.of_dots(3, 8)
	known.known = true
	var hidden := Treasure.of_dots(2, 5)
	s.resolver().set_carried([known, hidden] as Array[Treasure])
	var panel := LedgerPanelModel.from(s)
	assert_eq(panel.relics.size(), 2)
	assert_eq(panel.relics[0].points, "8 RP")
	assert_eq(panel.relics[0].numeral, "III")
	assert_eq(panel.relics[1].points, "4-6 RP?")
	assert_eq(panel.relics[1].numeral, "II")
	assert_eq(panel.total_label, "PACK +%d-%d RP?" % [panel.ledger.ghost_min, panel.ledger.ghost_max])


func test_a_pack_of_known_relics_totals_exactly():
	var s := _session()
	var a := Treasure.of_dots(3, 8)
	a.known = true
	var b := Treasure.of_dots(1, 2)
	b.known = true
	s.resolver().set_carried([a, b] as Array[Treasure])
	assert_eq(LedgerPanelModel.from(s).total_label, "PACK +10 RP")


func test_extra_relics_beyond_the_row_limit_are_counted():
	var s := _session()
	var loot: Array[Treasure] = []
	for i in LedgerPanelModel.MAX_ROWS + 3:
		loot.append(Treasure.of_dots(1, 2))
	s.resolver().set_carried(loot)
	var panel := LedgerPanelModel.from(s)
	assert_eq(panel.relics.size(), LedgerPanelModel.MAX_ROWS)
	assert_eq(panel.more, 3)


func test_the_panel_follows_the_press_ledger_on_the_workbench_screen():
	var s := _session()
	var relic := Treasure.of_dots(3, 8)
	relic.known = true
	s.resolver().set_carried([relic] as Array[Treasure])
	s.resolver().extracted = true
	s.finish_dive_if_over()
	assert_eq(s.screen, GameSession.SCREEN_WORKBENCH)
	s.bank_relic(0)
	assert_eq(LedgerPanelModel.from(s).ledger.ghost_known, LedgerModel.for_press(s).ghost_known)
	assert_eq(LedgerPanelModel.from(s).ledger.ghost_known, 8)


func test_the_legend_names_slot_strength_flush_and_every_terrain_kind():
	var titles := LegendModel.entries().map(func(e: LegendModel.Entry) -> String: return e.title)
	for expected in ["SLOT = POWER", "FLUSH 3-4", "FLUSH 5", "SAND", "RELIC I-V", "RUIN STACK", "CORAL", "CURRENT", "VENT"]:
		assert_has(titles, expected)


func test_every_terrain_row_carries_a_badge():
	var in_terrain := false
	for entry in LegendModel.entries():
		if entry.kind == LegendModel.Kind.HEADING:
			in_terrain = entry.title == "TERRAIN"
		elif in_terrain:
			assert_not_null(entry.badge, entry.title)


func test_the_legend_lists_the_shortcuts():
	assert_eq(LegendModel.shortcut_keys(), ["1-5", "SPACE"] as Array[String])


func test_the_legend_flush_rows_match_the_belt_tab_labels():
	assert_eq(FlushLabels.for_slot(5), "+1 BAT")
	assert_eq(FlushLabels.for_slot(4), "CYCLE")
	assert_eq(FlushLabels.for_slot(3), "CYCLE")
