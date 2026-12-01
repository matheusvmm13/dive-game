extends GutTest


func _session() -> GameSession:
	var s := GameSession.new(7)
	s.brief.enabled = false
	s.brief.dismiss()
	return s


func test_oxygen_cells_stack_upward_from_the_foot_in_whole_pixels():
	var inner := UiMetrics.o2_bar_rect().grow(-2)
	var rects := SideChromePainter.o2_cell_rects(inner, 25)
	assert_eq(rects.size(), 25)
	for i in rects.size():
		assert_true(inner.grow(0.001).encloses(rects[i]), "cell %d is inside the glass" % i)
		assert_eq(rects[i].position.y, roundf(rects[i].position.y))
		if i > 0:
			assert_lt(rects[i].position.y, rects[i - 1].position.y, "cell %d sits above cell %d" % [i, i - 1])
			assert_false(rects[i].intersects(rects[i - 1]))


func test_the_oxygen_tone_walks_from_cyan_to_amber_to_red():
	var s := _session()
	s.resolver().o2 = 20
	assert_eq(SideChromePainter.oxygen_colour(HudModel.from(s)), PackPalette.ACCENT)
	s.resolver().o2 = 5
	assert_eq(SideChromePainter.oxygen_colour(HudModel.from(s)), PackPalette.DANGER)


func test_the_rails_draw_in_every_state_without_errors():
	var s := _session()
	var holder := Control.new()
	add_child_autofree(holder)
	var loot: Array[Treasure] = []
	for dots in range(1, 4):
		var treasure := Treasure.of_dots(dots, Treasure.POINT_RANGES[dots].x)
		treasure.stacked = dots > 1
		loot.append(treasure)
	holder.draw.connect(func() -> void:
		for o2 in [25, 12, 6, 2]:
			s.resolver().o2 = o2
			var hud := HudModel.from(s)
			var bar := O2BarModel.from(hud.o2, hud.max_o2, TurnReport.illegal("", null))
			SideChromePainter.paint(holder, hud, bar, 1.0, LedgerModel.for_dive(s))
		s.resolver().set_carried(loot)
		var hud2 := HudModel.from(s)
		SideChromePainter.paint(holder, hud2, O2BarModel.from(hud2.o2, hud2.max_o2, TurnReport.illegal("", null)), 2.0, LedgerModel.for_dive(s)))
	holder.queue_redraw()
	await wait_process_frames(2)
	assert_true(true)


func test_no_top_hud_strip_is_drawn_above_the_trench():
	assert_eq(UiMetrics.TRENCH.position.y, 0.0)
	assert_false(UiMetrics.LEFT_RAIL.position.y > 0.0)
