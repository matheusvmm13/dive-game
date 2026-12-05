extends GutTest

const PATH := "user://test_coach_progress.cfg"

const REB := ConveyorState.ID_REBREATHER
const SALV := ConveyorState.ID_SALVAGE
const PROPS := ConveyorState.ID_PROPELLERS

var _progress: TutorialProgress


func before_each() -> void:
	DirAccess.remove_absolute(PATH)
	_progress = TutorialProgress.new(PATH)


func after_all() -> void:
	DirAccess.remove_absolute(PATH)


func _tutorial() -> GameSession:
	var s := GameSession.new(1, _progress)
	s.start_tutorial()
	return s


func _step(s: GameSession) -> int:
	var prompt := s.tutorial.prompt()
	return prompt.step if prompt != null else TutorialCoach.Step.NONE


## Step 1 done by real planner calls: select Propellers, tap the tile three down.
func _dive_three(s: GameSession) -> void:
	s.tap_card(3)
	var landing: TurnPlanner.Destination = s.planner.destinations().filter(func(d): return d.depth == 3)[0]
	s.tap_destination(landing)


## Steps 1-3 done: on the 1-dot tile with the relic in the pack.
func _grab_relic(s: GameSession) -> void:
	_dive_three(s)
	s.tutorial.dismiss()
	s.tap_card(3)
	s.tap_card(3)


# --- step 1: the belt ---------------------------------------------------------------

func test_the_tutorial_opens_by_spotlighting_propellers_in_slot_three():
	var s := _tutorial()
	var prompt := s.tutorial.prompt()
	assert_eq(prompt.step, TutorialCoach.Step.BELT)
	assert_eq(prompt.text, "Slot position = Action Power. Tap Propellers (3) to dive 3 tiles down.")
	assert_eq(prompt.slot, 3)
	assert_true(prompt.dim)
	assert_eq(s.resolver().conveyor.slots[2], PROPS)
	assert_eq(s.resolver().conveyor.slots.size(), 3)


func test_step_one_only_accepts_propellers_and_the_tile_three_down():
	var s := _tutorial()
	assert_true(s.tutorial.is_locked())
	assert_false(s.tutorial.permits_slot(1))
	assert_false(s.tutorial.permits_slot(2))
	assert_true(s.tutorial.permits_slot(3))
	assert_false(s.tutorial.permits_flush())
	assert_false(s.tutorial.permits_tray())
	assert_false(s.tutorial.permits_row(2))
	assert_true(s.tutorial.permits_row(3))


# --- step 2: the slide --------------------------------------------------------------------

func test_after_the_first_card_the_shifted_cards_pulse_with_the_slide_message():
	var s := _tutorial()
	_dive_three(s)
	var prompt := s.tutorial.prompt()
	assert_eq(prompt.step, TutorialCoach.Step.SLIDE)
	assert_eq(prompt.text, "Used cards reset to Slot 1. Unused cards slide right and grow stronger.")
	assert_eq(prompt.pulse_slots, [2, 3] as Array[int])
	assert_false(prompt.dim)
	assert_eq(s.resolver().conveyor.slot_names(), ConveyorState.strings([PROPS, REB, SALV]))
	assert_false(s.tutorial.is_locked(), "the slide message teaches, it does not gate")


# --- step 3: the pickup -----------------------------------------------------------------------

func test_dismissing_the_slide_message_reveals_the_pickup_step_on_the_one_dot_tile():
	var s := _tutorial()
	_dive_three(s)
	s.tutorial.dismiss()
	var prompt := s.tutorial.prompt()
	assert_eq(prompt.step, TutorialCoach.Step.PICKUP)
	assert_eq(prompt.text, "Tap Salvage to grab the relic. Relics hide their tier until you lift them. Each relic drains 1 extra O2 per turn and slows you down!")
	assert_eq(prompt.slot, 3)
	assert_true(prompt.o2, "the oxygen counter is spotlighted too")
	assert_true(prompt.dim)
	assert_eq(s.resolver().o2, 23)
	assert_eq(s.resolver().conveyor.slots[2], SALV)
	assert_eq(s.resolver().current_tile().highest_dots(), 1)


func test_the_pickup_step_only_accepts_salvage():
	var s := _tutorial()
	_dive_three(s)
	s.tutorial.dismiss()
	assert_true(s.tutorial.is_locked())
	assert_true(s.tutorial.permits_slot(3))
	assert_false(s.tutorial.permits_slot(1))
	assert_false(s.tutorial.permits_row(1))
	assert_false(s.tutorial.permits_flush())


func test_grabbing_the_relic_clears_the_prompt_and_the_lock():
	var s := _tutorial()
	_grab_relic(s)
	assert_eq(s.resolver().carried.size(), 1)
	assert_eq(_step(s), TutorialCoach.Step.NONE)
	assert_false(s.tutorial.is_locked())


func test_acting_while_the_slide_message_is_up_skips_what_no_longer_applies():
	var s := _tutorial()
	_dive_three(s)
	s.tap_card(3)
	s.tap_card(3)
	assert_eq(s.resolver().carried.size(), 1, "the player went straight to Salvage")
	assert_eq(_step(s), TutorialCoach.Step.NONE)


# --- step 4: low air ---------------------------------------------------------------------------

func _retreat_one_tile(s: GameSession) -> void:
	var slot := s.resolver().conveyor.slots.find(PROPS) + 1
	s.tap_card(slot)
	var step_up: TurnPlanner.Destination = s.planner.destinations().filter(func(d): return d.depth == s.resolver().depth - 1)[0]
	s.tap_destination(step_up)


func test_low_air_with_a_relic_pulses_the_submarine():
	var s := _tutorial()
	_grab_relic(s)
	s.resolver().o2 = 14
	_retreat_one_tile(s)
	assert_eq(s.resolver().o2, 12)
	var prompt := s.tutorial.prompt()
	assert_eq(prompt.step, TutorialCoach.Step.LOW_AIR)
	assert_eq(prompt.text, "Air is getting low! Head back to the submarine before hitting 0 O2, or you'll drop everything.")
	assert_true(prompt.submarine)
	assert_false(prompt.dim)
	assert_false(s.tutorial.is_locked())


func test_low_air_does_not_fire_above_twelve_or_without_a_relic():
	var s := _tutorial()
	_grab_relic(s)
	s.resolver().o2 = 15
	_retreat_one_tile(s)
	assert_eq(s.resolver().o2, 13)
	assert_eq(_step(s), TutorialCoach.Step.NONE, "13 is above the threshold")

	var empty := _tutorial()
	_dive_three(empty)
	empty.tutorial.dismiss()
	empty.tutorial.dismiss()
	empty.resolver().o2 = 8
	empty.tap_card(2)
	empty.tap_card(2)
	assert_eq(empty.resolver().carried.size(), 0)
	assert_ne(_step(empty), TutorialCoach.Step.LOW_AIR, "low air without a relic is not the lesson")


func test_each_prompt_is_shown_only_once():
	var s := _tutorial()
	_grab_relic(s)
	s.resolver().o2 = 14
	_retreat_one_tile(s)
	s.tutorial.dismiss()
	assert_eq(_step(s), TutorialCoach.Step.NONE)
	_retreat_one_tile(s)
	assert_eq(_step(s), TutorialCoach.Step.NONE, "low air was already taught")


# --- step 5: the collapse ----------------------------------------------------------------------------

func _surface_with_relic(s: GameSession) -> void:
	_grab_relic(s)
	s.resolver().depth = 1
	s.planner.tap_card(s.resolver().conveyor.slots.find(PROPS) + 1)
	var home: TurnPlanner.Destination = s.planner.destinations().filter(func(d): return d.is_submarine)[0]
	s.tap_destination(home)


func test_leaving_a_dive_clears_whatever_prompt_was_up():
	var s := _tutorial()
	_grab_relic(s)
	s.resolver().o2 = 14
	_retreat_one_tile(s)
	assert_eq(_step(s), TutorialCoach.Step.LOW_AIR)
	s.resolver().depth = 1
	_retreat_one_tile(s)
	assert_eq(s.screen, GameSession.SCREEN_WORKBENCH)
	assert_eq(_step(s), TutorialCoach.Step.WORKBENCH, "leaving the dive swaps the prompt for the press lesson")


func test_starting_dive_two_teaches_the_collapse_and_hands_over_the_animation():
	var s := _tutorial()
	_surface_with_relic(s)
	assert_eq(s.screen, GameSession.SCREEN_WORKBENCH)
	BenchHelper.proceed(s)
	assert_eq(s.screen, GameSession.SCREEN_DIVING)
	var prompt := s.tutorial.prompt()
	assert_eq(prompt.step, TutorialCoach.Step.COLLAPSE)
	assert_eq(prompt.text, "Empty tiles vanish between dives, pulling deeper relics closer to the surface.")
	assert_true(prompt.trench)
	var plan := s.tutorial.take_collapse()
	assert_not_null(plan)
	assert_eq(plan.vanished().size(), 5)
	assert_eq(plan.survivors().size(), 3)
	assert_null(s.tutorial.take_collapse(), "the animation is handed over once")
	assert_eq(s.resolver().conveyor.slots.size(), 5, "dive 2 has the full belt")


func test_dismissing_the_collapse_step_leaves_the_coach_watching_for_later_lessons():
	var s := _tutorial()
	_surface_with_relic(s)
	BenchHelper.proceed(s)
	s.tutorial.dismiss()
	assert_true(s.tutorial.is_active())
	assert_eq(_step(s), TutorialCoach.Step.NONE)
	assert_false(_progress.is_completed(), "a lesson counts when it is won, not when its last prompt is closed")


func test_a_blackout_in_dive_one_still_shows_the_collapse_in_dive_two():
	var s := _tutorial()
	_grab_relic(s)
	s.resolver().blacked_out = true
	s.finish_dive_if_over()
	assert_true(s.continue_from_intermission())
	assert_eq(_step(s), TutorialCoach.Step.COLLAPSE)


# --- skipping and inactive coaches -------------------------------------------------------------------

func test_skip_ends_the_tutorial_at_once_and_remembers_it():
	var s := _tutorial()
	s.tutorial.skip()
	assert_eq(_step(s), TutorialCoach.Step.NONE)
	assert_false(s.tutorial.is_active())
	assert_false(s.tutorial.is_locked())
	assert_true(_progress.is_completed())
	_dive_three(s)
	assert_eq(_step(s), TutorialCoach.Step.NONE)


func test_dismissing_with_nothing_showing_does_nothing():
	var s := _tutorial()
	s.tutorial.skip()
	s.tutorial.dismiss()
	assert_false(s.tutorial.is_locked())


func test_a_normal_level_has_no_tutorial():
	var s := GameSession.new(3, _progress)
	assert_false(s.tutorial.is_active())
	assert_null(s.tutorial.prompt())
	assert_true(s.tutorial.permits_slot(1))
	assert_true(s.tutorial.permits_row(7))


func test_losing_the_lesson_does_not_complete_it():
	var s := _tutorial()
	s.run.state.level = StratumConfig.new(1, 99)
	s.resolver().blacked_out = true
	s.finish_dive_if_over()
	assert_eq(s.screen, GameSession.SCREEN_RESULT)
	assert_false(_progress.is_completed())
	assert_eq(_progress.levels_done(), 0)


func test_winning_the_lesson_marks_it_done():
	var s := _tutorial()
	s.run.state.level = StratumConfig.new(3, 1)
	s.resolver().set_carried([Treasure.of_dots(2, 5)] as Array[Treasure])
	s.resolver().extracted = true
	s.finish_dive_if_over()
	BenchHelper.proceed(s)
	assert_eq(s.screen, GameSession.SCREEN_RESULT)
	assert_eq(_progress.levels_done(), 1)


func test_starting_a_normal_level_switches_the_coach_off():
	var s := _tutorial()
	s.restart(5)
	assert_false(s.tutorial.is_active())
	assert_null(s.tutorial.prompt())


func test_replaying_the_tutorial_starts_from_step_one_again():
	var s := _tutorial()
	_dive_three(s)
	s.start_tutorial()
	assert_eq(_step(s), TutorialCoach.Step.BELT)
	assert_eq(s.resolver().depth, 0)


func test_the_session_without_a_progress_store_still_runs_the_tutorial():
	var s := GameSession.new(1)
	s.start_tutorial()
	assert_eq(_step(s), TutorialCoach.Step.BELT)
	s.tutorial.skip()
	assert_false(s.tutorial.is_active())


func test_the_coach_announces_changes_so_views_can_redraw():
	var s := _tutorial()
	var count := [0]
	s.tutorial.changed.connect(func() -> void: count[0] += 1)
	_dive_three(s)
	s.tutorial.dismiss()
	assert_gt(count[0], 1)


# --- the Salvage Press lesson ------------------------------------------------------------------------

func test_the_first_surfaced_backpack_teaches_bank_versus_melt_in_one_prompt():
	var s := _tutorial()
	_surface_with_relic(s)
	assert_eq(s.screen, GameSession.SCREEN_WORKBENCH)
	var prompt := s.tutorial.prompt()
	assert_eq(prompt.step, TutorialCoach.Step.WORKBENCH)
	assert_string_contains(prompt.text, "ARCHIVE")
	assert_string_contains(prompt.text, "SCRAP")
	assert_false(prompt.dim)
	assert_false(s.tutorial.is_locked(), "the press is never locked to one tap")


func test_the_press_prompt_is_dismissed_and_not_shown_again():
	var s := _tutorial()
	_surface_with_relic(s)
	s.tutorial.dismiss()
	assert_eq(_step(s), TutorialCoach.Step.NONE)
	s.tutorial.on_screen(GameSession.SCREEN_WORKBENCH)
	assert_eq(_step(s), TutorialCoach.Step.NONE, "each lesson is taught once")


func test_the_press_prompt_goes_away_when_the_dive_resumes():
	var s := _tutorial()
	_surface_with_relic(s)
	BenchHelper.proceed(s)
	assert_ne(_step(s), TutorialCoach.Step.WORKBENCH)


func test_no_press_prompt_after_skipping_or_outside_the_first_lesson():
	var skipped := _tutorial()
	skipped.tutorial.skip()
	_surface_with_relic(skipped)
	assert_eq(_step(skipped), TutorialCoach.Step.NONE)
	var normal := GameSession.new(5, _progress)
	normal.start_free_level(5, 0)
	normal.resolver().set_carried([Treasure.of_dots(1, 2)] as Array[Treasure])
	normal.resolver().extracted = true
	normal.finish_dive_if_over()
	assert_eq(normal.screen, GameSession.SCREEN_WORKBENCH)
	assert_null(normal.tutorial.prompt())


func test_every_locked_step_has_a_hint() -> void:
	for step in TutorialCoach.Step.values():
		if step == TutorialCoach.Step.NONE or not TutorialCoach.TEXT.has(step):
			continue
		var session := _tutorial()
		session.tutorial._current = session.tutorial._build(step)
		var prompt := session.tutorial.prompt()
		assert_not_null(prompt, "step %d builds" % step)
		if prompt != null and prompt.expected_slot > 0:
			assert_ne(prompt.hint, "", "step %d has a hint" % step)
