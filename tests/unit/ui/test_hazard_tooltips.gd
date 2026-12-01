extends GutTest

const PATH := "user://test_tooltip_progress.cfg"

const REB := ConveyorState.ID_REBREATHER
const SALV := ConveyorState.ID_SALVAGE
const PROPS := ConveyorState.ID_PROPELLERS
const TOW := ConveyorState.ID_TOW
const SONAR := ConveyorState.ID_SONAR

const CORAL_TEXT := "Brittle Coral: Costs +1 Movement to smash through, clearing the path permanently."
const CURRENT_TEXT := "Ocean Current: Pushes you 1-2 tiles in the arrow's direction at turn end."


func before_each() -> void:
	DirAccess.remove_absolute(PATH)


func after_all() -> void:
	DirAccess.remove_absolute(PATH)


func _hazards() -> GameSession:
	var s := GameSession.new(1, TutorialProgress.new(PATH))
	s.start_tutorial(4)
	return s


func _tooltip(s: GameSession, hover: TurnPlanner.Destination = null) -> HazardTooltips.Tooltip:
	return HazardTooltips.for_session(s, hover)


func test_the_tooltip_texts_are_the_taught_wording():
	assert_eq(HazardTooltips.CORAL_TEXT, CORAL_TEXT)
	assert_eq(HazardTooltips.CURRENT_TEXT, CURRENT_TEXT)


func test_nothing_shows_before_a_card_is_selected():
	assert_null(_tooltip(_hazards()))


func test_selecting_propellers_with_coral_in_the_path_explains_the_coral():
	var s := _hazards()
	s.resolver().conveyor.slots = [REB, SALV, SONAR, TOW, PROPS] as Array[String]
	s.planner.tap_card(5)
	var tip := _tooltip(s)
	assert_not_null(tip)
	assert_eq(tip.kind, HazardTooltips.Kind.CORAL)
	assert_eq(tip.text, CORAL_TEXT)
	assert_eq(tip.row, 3, "the coral sits at depth 3")


func test_no_coral_tooltip_while_the_coral_is_out_of_reach():
	var s := _hazards()
	s.resolver().conveyor.slots = [PROPS, REB, SALV, SONAR, TOW] as Array[String]
	s.planner.tap_card(1)
	assert_null(_tooltip(s), "one tile of movement never reaches depth 3")


func test_only_propellers_explain_the_coral():
	var s := _hazards()
	s.resolver().conveyor.slots = [REB, SALV, SONAR, PROPS, TOW] as Array[String]
	s.resolver().depth = 4
	s.planner.tap_card(5)
	var tip := _tooltip(s)
	assert_true(tip == null or tip.kind != HazardTooltips.Kind.CORAL, "Tow Cable pulls up through the coral without the lesson")


func test_a_smashed_coral_stops_being_explained():
	var s := _hazards()
	s.resolver().conveyor.slots = [REB, SALV, SONAR, TOW, PROPS] as Array[String]
	s.run.trench.tile_at(3).smash()
	s.planner.tap_card(5)
	assert_ne(_tooltip(s).kind if _tooltip(s) != null else -1, HazardTooltips.Kind.CORAL)


func _past_the_coral() -> GameSession:
	var s := _hazards()
	s.run.trench.tile_at(3).smash()
	s.resolver().depth = 4
	s.resolver().conveyor.slots = [REB, SALV, SONAR, TOW, PROPS] as Array[String]
	return s


func test_previewing_a_move_onto_the_current_explains_the_current():
	var s := _past_the_coral()
	s.planner.tap_card(5)
	var tip := _tooltip(s)
	assert_not_null(tip)
	assert_eq(tip.kind, HazardTooltips.Kind.CURRENT)
	assert_eq(tip.text, CURRENT_TEXT)
	assert_eq(tip.row, TutorialCampaign.CURRENT_DEPTH)


func test_hovering_a_current_destination_shows_the_current_tooltip():
	var s := _past_the_coral()
	s.planner.tap_card(5)
	var hover: TurnPlanner.Destination = s.planner.destinations().filter(func(d): return d.depth == TutorialCampaign.CURRENT_DEPTH)[0]
	var tip := _tooltip(s, hover)
	assert_eq(tip.kind, HazardTooltips.Kind.CURRENT)


func test_hovering_a_plain_tile_falls_back_to_the_preview_rules():
	var s := _past_the_coral()
	s.planner.tap_card(5)
	var plain: TurnPlanner.Destination = s.planner.destinations().filter(func(d): return d.depth == 5)[0]
	assert_eq(_tooltip(s, plain).kind, HazardTooltips.Kind.CURRENT)


func test_no_current_tooltip_when_no_reachable_tile_has_one():
	var s := _past_the_coral()
	s.resolver().depth = 8
	s.resolver().conveyor.slots = [PROPS, REB, SALV, SONAR, TOW] as Array[String]
	s.planner.tap_card(1)
	var tip := _tooltip(s)
	assert_true(tip == null or tip.kind != HazardTooltips.Kind.CURRENT)


func test_other_levels_and_normal_play_show_no_hazard_tooltips():
	var normal := GameSession.new(3, TutorialProgress.new(PATH))
	normal.planner.tap_card(5)
	assert_null(_tooltip(normal))
	var l1 := GameSession.new(1, TutorialProgress.new(PATH))
	l1.start_tutorial(1)
	l1.tutorial.skip()
	l1.planner.tap_card(3)
	assert_null(_tooltip(l1))


func test_a_skipped_tutorial_silences_the_tooltips():
	var s := _hazards()
	s.resolver().conveyor.slots = [REB, SALV, SONAR, TOW, PROPS] as Array[String]
	s.planner.tap_card(5)
	assert_not_null(_tooltip(s))
	s.tutorial.skip()
	assert_null(_tooltip(s))


func test_for_destinations_reuses_cached_destinations_without_recomputing():
	var s := _hazards()
	s.resolver().conveyor.slots = [REB, SALV, SONAR, TOW, PROPS] as Array[String]
	s.planner.tap_card(5)
	var cached := s.planner.destinations()
	var tip := HazardTooltips.for_destinations(s, cached, null)
	assert_not_null(tip)
	assert_eq(tip.kind, HazardTooltips.Kind.CORAL)
	assert_eq(tip.row, 3)
	assert_null(HazardTooltips.for_destinations(s, [] as Array[TurnPlanner.Destination], null))
