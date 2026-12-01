extends GutTest


func test_the_edge_pulse_starts_at_six_oxygen():
	assert_eq(OxygenAlert.edge_pulse(7), 0.0)
	assert_gt(OxygenAlert.edge_pulse(6), 0.0)
	assert_gt(OxygenAlert.edge_pulse(1), OxygenAlert.edge_pulse(6))


func test_the_edge_pulse_keeps_on_through_empty_and_never_exceeds_one():
	assert_gt(OxygenAlert.edge_pulse(0), 0.0)
	for o2 in range(0, 26):
		assert_between(OxygenAlert.edge_pulse(o2), 0.0, 1.0)


func test_the_pulse_only_gets_stronger_as_air_runs_out():
	var previous := 0.0
	for o2 in range(7, -1, -1):
		var strength := OxygenAlert.edge_pulse(o2)
		assert_gte(strength, previous, "o2 %d" % o2)
		previous = strength


func test_the_hud_model_carries_the_pulse_for_the_current_oxygen():
	var session := GameSession.new(7)
	session.resolver().o2 = 12
	assert_eq(HudModel.from(session).edge_pulse, 0.0)
	session.resolver().o2 = 6
	assert_eq(HudModel.from(session).edge_pulse, OxygenAlert.edge_pulse(6))


func test_the_pulse_is_additive_the_crimson_vignette_still_starts_at_five():
	assert_eq(OxygenAlert.vignette(6), 0.0)
	assert_gt(OxygenAlert.vignette(5), 0.0)
	assert_gt(OxygenAlert.edge_pulse(6), 0.0)


func test_the_painted_alpha_is_subtle_and_breathes():
	var lo := 1.0
	var hi := 0.0
	for step in 40:
		var alpha := EdgePulse.alpha(OxygenAlert.edge_pulse(6), step * 0.05)
		lo = minf(lo, alpha)
		hi = maxf(hi, alpha)
	assert_lt(hi, 0.4, "subtle at six oxygen")
	assert_lt(EdgePulse.alpha(1.0, 0.0), 0.75, "never solid")
	assert_gt(hi, lo + 0.1, "it pulses")
	assert_eq(EdgePulse.alpha(0.0, 0.3), 0.0)


func test_the_bands_stay_on_the_playfield_edges():
	for rect in EdgePulse.bands(Rect2(0, 0, 270, 480)):
		assert_true(Rect2(0, 0, 270, 480).encloses(rect))
	assert_eq(EdgePulse.bands(Rect2(0, 0, 270, 480)).size(), EdgePulse.BAND_COUNT * 4)


func test_the_game_screen_draws_the_pulse_at_six_oxygen_without_errors():
	var holder := Control.new()
	add_child_autofree(holder)
	holder.draw.connect(func() -> void:
		EdgePulse.paint(holder, Rect2(0, 0, 270, 480), 0.4, 1.2))
	holder.queue_redraw()
	await wait_process_frames(2)
	assert_true(holder.is_inside_tree())
