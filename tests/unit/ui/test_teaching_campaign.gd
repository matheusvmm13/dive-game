extends GutTest

const PATH := "user://test_campaign_progress.cfg"

const REB := ConveyorState.ID_REBREATHER
const SALV := ConveyorState.ID_SALVAGE
const PROPS := ConveyorState.ID_PROPELLERS
const SONAR := ConveyorState.ID_SONAR

const SONAR_TEXT := "Sonar reveals the exact point values of hidden relics ahead."
const FORK_TEXT := "The trench splits! Choose the safe fast lane or the risky relic lane."
const GADGET_TEXT := "Gadgets are free single-use tools. Play them anytime without shifting your belt."

var _progress: TutorialProgress


func before_each() -> void:
	DirAccess.remove_absolute(PATH)
	_progress = TutorialProgress.new(PATH)


func after_all() -> void:
	DirAccess.remove_absolute(PATH)


func _lesson(level_number: int) -> GameSession:
	var s := GameSession.new(1, _progress)
	s.start_tutorial(level_number)
	return s


func _step(s: GameSession) -> int:
	var prompt := s.tutorial.prompt()
	return prompt.step if prompt != null else TutorialCoach.Step.NONE


func _win(s: GameSession) -> void:
	s.run.state.level = LevelConfig.new(3, 1)
	s.resolver().set_carried([Treasure.of_dots(2, 5)] as Array[Treasure])
	s.resolver().extracted = true
	s.finish_dive_if_over()
	BenchHelper.proceed(s)


func _lose(s: GameSession) -> void:
	s.run.state.level = LevelConfig.new(1, 99)
	s.resolver().blacked_out = true
	s.finish_dive_if_over()


# --- level 2: Sonar clicks onto slot 4 ---------------------------------------------------

func test_level_two_opens_by_spotlighting_sonar_and_a_two_dot_tile_ahead():
	var s := _lesson(2)
	var prompt := s.tutorial.prompt()
	assert_eq(prompt.step, TutorialCoach.Step.SONAR)
	assert_eq(prompt.text, SONAR_TEXT)
	assert_eq(prompt.slot, 4)
	assert_eq(prompt.tile_row, TutorialCampaign.SONAR_TARGET_DEPTH)
	assert_true(prompt.dim)
	assert_eq(s.resolver().conveyor.slots[3], SONAR)
	assert_eq(s.tutorial_level, 2)


func test_the_sonar_lesson_points_at_the_nearest_two_dot_tile_not_yet_revealed():
	var s := _lesson(2)
	s.run.trench.tile_at(TutorialCampaign.SONAR_TARGET_DEPTH).revealed = true
	s.tutorial.begin_level()
	assert_eq(s.tutorial.prompt().tile_row, 7, "the next unrevealed 2-dot is deeper")


func test_the_sonar_lesson_waits_for_sonar_and_nothing_else():
	var s := _lesson(2)
	assert_true(s.tutorial.is_locked())
	assert_true(s.tutorial.permits_slot(4))
	assert_false(s.tutorial.permits_slot(3))
	assert_false(s.tutorial.permits_flush())
	assert_false(s.tutorial.permits_row(1))


func test_playing_sonar_reveals_the_tile_and_clears_the_prompt():
	var s := _lesson(2)
	s.tap_card(4)
	s.tap_card(4)
	assert_true(s.run.trench.tile_at(TutorialCampaign.SONAR_TARGET_DEPTH).revealed)
	assert_eq(_step(s), TutorialCoach.Step.NONE)
	assert_false(s.tutorial.is_locked())


func test_the_sonar_lesson_does_not_come_back():
	var s := _lesson(2)
	s.tutorial.dismiss()
	s.tap_card(4)
	s.tap_card(4)
	s.tap_card(1)
	s.tap_card(1)
	assert_eq(_step(s), TutorialCoach.Step.NONE)


func test_the_first_lesson_belt_prompts_do_not_appear_in_level_two():
	var s := _lesson(2)
	s.tutorial.dismiss()
	s.tap_card(3)
	var landing: TurnPlanner.Destination = s.planner.destinations()[0]
	s.tap_destination(landing)
	assert_eq(_step(s), TutorialCoach.Step.NONE, "the slide lesson belongs to level one")


# --- level 3: the fork -----------------------------------------------------------------------

func test_level_three_announces_the_split_from_the_submarine_with_both_lanes_pulsing():
	var s := _lesson(3)
	var prompt := s.tutorial.prompt()
	assert_eq(prompt.step, TutorialCoach.Step.FORK)
	assert_eq(prompt.text, FORK_TEXT)
	assert_eq(prompt.fork_rows, Vector2i(1, 3), "starts at depth 1 and spans the longer lane")
	assert_false(prompt.dim)
	assert_false(s.tutorial.is_locked(), "choosing is the lesson, nothing is forced")
	assert_eq(s.resolver().conveyor.slots.size(), 5)


func test_the_fork_prompt_shows_once_and_dismisses_with_a_tap():
	var s := _lesson(3)
	s.tutorial.dismiss()
	assert_eq(_step(s), TutorialCoach.Step.NONE)
	s.planner.tap_card(5)
	s.tap_destination(s.planner.destinations().filter(func(d): return d.depth == 1)[0])
	assert_eq(_step(s), TutorialCoach.Step.NONE)


func test_the_fork_prompt_is_cleared_as_soon_as_the_player_acts():
	var s := _lesson(3)
	s.planner.tap_card(5)
	s.tap_destination(s.planner.destinations().filter(func(d): return d.depth == 2 and d.column == TrenchLayout.RIGHT)[0])
	assert_eq(_step(s), TutorialCoach.Step.NONE)
	assert_eq(s.run.trench.forks()[0].chosen, 1)


func test_other_levels_have_no_fork_prompt():
	assert_eq(_step(_lesson(2)), TutorialCoach.Step.SONAR)
	assert_ne(_step(_lesson(4)), TutorialCoach.Step.FORK)


# --- the first gadget -----------------------------------------------------------------------------

func _gain_gadget(s: GameSession, gadget: String = Gadgets.SPARE_O2_CANISTER) -> void:
	s.run.state.hand.offer([gadget] as Array[String], 1)
	s.choose_offer([0] as Array[int])


func test_gaining_the_first_gadget_spotlights_the_tray():
	var s := _lesson(4)
	_gain_gadget(s)
	var prompt := s.tutorial.prompt()
	assert_eq(prompt.step, TutorialCoach.Step.GADGET)
	assert_eq(prompt.text, GADGET_TEXT)
	assert_true(prompt.tray)
	assert_true(prompt.dim)
	assert_false(s.tutorial.is_locked())


func test_only_the_first_gadget_triggers_the_lesson():
	var s := _lesson(4)
	_gain_gadget(s)
	s.tutorial.dismiss()
	_gain_gadget(s, Gadgets.REVERSE_GEAR)
	assert_eq(_step(s), TutorialCoach.Step.NONE)


func test_gaining_a_gadget_again_after_using_the_first_does_not_repeat_the_lesson():
	var s := _lesson(4)
	_gain_gadget(s)
	s.tutorial.dismiss()
	s.run.state.hand.remove(Gadgets.SPARE_O2_CANISTER)
	_gain_gadget(s)
	assert_eq(_step(s), TutorialCoach.Step.NONE)


func test_a_gadget_already_in_the_hand_does_not_count_as_the_first():
	var s := _lesson(4)
	s.run.state.hand.add(Gadgets.REVERSE_GEAR)
	_gain_gadget(s)
	assert_eq(_step(s), TutorialCoach.Step.NONE)


func test_a_refused_choice_is_not_a_gain():
	var s := _lesson(4)
	s.run.state.hand.offer([Gadgets.REVERSE_GEAR] as Array[String], 1)
	assert_false(s.choose_offer([5] as Array[int]))
	assert_eq(_step(s), TutorialCoach.Step.NONE)


func test_choosing_nothing_from_an_offer_teaches_nothing():
	var s := _lesson(4)
	s.run.state.hand.offer([Gadgets.REVERSE_GEAR] as Array[String], 1)
	assert_true(s.choose_offer([] as Array[int]))
	assert_eq(_step(s), TutorialCoach.Step.NONE)


func test_the_gadget_lesson_waits_behind_a_prompt_that_is_already_showing():
	var s := _lesson(3)
	assert_eq(_step(s), TutorialCoach.Step.FORK)
	_gain_gadget(s)
	assert_eq(_step(s), TutorialCoach.Step.FORK)
	s.tutorial.dismiss()
	assert_eq(_step(s), TutorialCoach.Step.GADGET)
	s.tutorial.dismiss()
	assert_eq(_step(s), TutorialCoach.Step.NONE)


func test_normal_play_and_skipped_tutorials_never_show_the_gadget_lesson():
	var normal := GameSession.new(3, _progress)
	_gain_gadget(normal)
	assert_null(normal.tutorial.prompt())
	var skipped := _lesson(4)
	skipped.tutorial.skip()
	_gain_gadget(skipped)
	assert_null(skipped.tutorial.prompt())


func test_melting_the_relic_after_dive_one_of_level_one_delivers_the_gadget_lesson_after_the_collapse():
	var s := _lesson(1)
	s.resolver().set_carried([Treasure.of_dots(1, 3)] as Array[Treasure])
	s.resolver().extracted = true
	s.finish_dive_if_over()
	assert_eq(_step(s), TutorialCoach.Step.WORKBENCH)
	s.tutorial.dismiss()
	s.melt_relic(0)
	s.pick_melt(0, 0)
	s.confirm_workbench()
	assert_eq(_step(s), TutorialCoach.Step.COLLAPSE)
	s.choose_offer([0] as Array[int])
	assert_eq(_step(s), TutorialCoach.Step.COLLAPSE, "still on the collapse")
	s.tutorial.dismiss()
	assert_eq(_step(s), TutorialCoach.Step.GADGET)


func test_the_gadget_lesson_is_only_taught_once_across_the_whole_campaign():
	var s := _lesson(1)
	_gain_gadget(s)
	s.tutorial.dismiss()
	s.run.state.level = LevelConfig.new(3, 1)
	_win(s)
	s.new_run()
	assert_eq(s.tutorial_level, 2)
	s.run.state.hand.gadgets.clear()
	_gain_gadget(s)
	assert_ne(_step(s), TutorialCoach.Step.GADGET)


# --- level 4: tooltips only ----------------------------------------------------------------

func test_level_four_teaches_through_tooltips_not_prompts():
	var s := _lesson(4)
	assert_null(s.tutorial.prompt())
	assert_true(s.tutorial.tooltips_enabled())
	assert_false(_lesson(2).tutorial.tooltips_enabled())
	assert_false(GameSession.new(1, _progress).tutorial.tooltips_enabled())


# --- progression --------------------------------------------------------------------------------------

func test_winning_a_lesson_saves_it_and_the_next_button_starts_the_next_lesson():
	var s := _lesson(1)
	_win(s)
	assert_eq(s.screen, GameSession.SCREEN_RESULT)
	assert_eq(_progress.levels_done(), 1)
	assert_eq(s.result_label(), "NEXT LESSON >>")
	s.new_run()
	assert_eq(s.tutorial_level, 2)
	assert_true(s.is_tutorial)
	assert_eq(s.resolver().conveyor.slot_names(), ConveyorState.TUTORIAL_ORDER_SONAR)
	assert_eq(_step(s), TutorialCoach.Step.SONAR)


func test_the_lessons_run_in_order_to_the_end_and_then_normal_levels_begin():
	var s := _lesson(1)
	for expected in [2, 3, 4]:
		_win(s)
		s.new_run()
		assert_eq(s.tutorial_level, expected)
	_win(s)
	assert_true(_progress.is_completed())
	assert_eq(s.result_label(), "NEW LEVEL >>")
	s.new_run()
	assert_eq(s.tutorial_level, 0)
	assert_false(s.is_tutorial)
	assert_eq(s.resolver().conveyor.slot_names(), ConveyorState.DEFAULT_ORDER)


func test_losing_a_lesson_offers_a_retry_of_the_same_lesson():
	var s := _lesson(2)
	_lose(s)
	assert_eq(s.screen, GameSession.SCREEN_RESULT)
	assert_eq(_progress.levels_done(), 0)
	assert_eq(s.result_label(), "RETRY LESSON >>")
	s.new_run()
	assert_eq(s.tutorial_level, 2)
	assert_eq(s.run.state.dive_number, 1)
	assert_eq(_step(s), TutorialCoach.Step.SONAR)


func test_skipping_the_tutorial_makes_the_next_level_a_normal_one():
	var s := _lesson(2)
	s.tutorial.skip()
	assert_true(_progress.is_completed())
	_win(s)
	assert_eq(s.result_label(), "NEW LEVEL >>")
	s.new_run()
	assert_eq(s.tutorial_level, 0)


func test_a_normal_levels_button_says_new_level():
	var s := GameSession.new(3, _progress)
	s.run.state.level = LevelConfig.new(1, 99)
	s.resolver().blacked_out = true
	s.finish_dive_if_over()
	assert_eq(s.result_label(), "NEW LEVEL >>")


func test_lessons_use_their_own_scripted_trench_and_level():
	for n in range(1, TutorialCampaign.LEVEL_COUNT + 1):
		var s := _lesson(n)
		assert_eq(s.run.state.level.quota, TutorialCampaign.level(n).quota)
		assert_eq(s.run.trench.all_tiles().size(), TutorialCampaign.trench(n).all_tiles().size())


func test_restarting_normally_leaves_the_campaign():
	var s := _lesson(3)
	s.restart(9)
	assert_eq(s.tutorial_level, 0)
	assert_false(s.tutorial.is_active())
