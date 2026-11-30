class_name GameSession
extends RefCounted

## One level as the UI sees it: the run loop, the planner for the current dive, and
## which screen is showing. Scenes call these methods and read the models; the
## rules all stay in src/core.

signal turn_resolved(report: TurnReport, cues: Array[int])
signal screen_changed(screen: int)

const SCREEN_DIVING := 0
const SCREEN_INTERMISSION := 1
const SCREEN_RESULT := 2


## How the last dive ended, for the banner on the intermission screen.
class DiveSummary:
	var outcome: String
	var points_banked: int
	var points_lost: int


var seed_value: int = 0
## Which free level this session is on (0 is the first); picks the dive count and quota.
var level_index: int = 0
## 0 for a normal level, otherwise which scripted lesson (1..TutorialCampaign.LEVEL_COUNT).
var tutorial_level: int = 0
var is_tutorial: bool:
	get:
		return tutorial_level > 0
var progress: TutorialProgress
var tutorial: TutorialCoach
var run: RunLoop
var planner: TurnPlanner
var screen: int = SCREEN_DIVING
var last_dive: DiveSummary = null


func _init(initial_seed: int = 0, store: TutorialProgress = null) -> void:
	progress = store
	tutorial = TutorialCoach.new(self, store)
	restart(initial_seed)


## A fresh first free level on `new_seed`.
func restart(new_seed: int) -> void:
	start_free_level(new_seed, 0)


## Free level number `index` (0 is the first) on `new_seed`: its dive count, quota and
## trench depth come from the level index.
func start_free_level(new_seed: int, index: int) -> void:
	tutorial_level = 0
	level_index = index
	var level := LevelConfig.for_level(index)
	_begin(new_seed, TrenchGenerator.generate(new_seed, level.depth), level, [] as Array[String])


## One of the scripted lessons: a hand-placed trench, maybe a short first belt, and
## the coach walking the player through it.
func start_tutorial(lesson: int = 1) -> void:
	tutorial_level = clampi(lesson, 1, TutorialCampaign.LEVEL_COUNT)
	_begin(tutorial_level - 1, TutorialCampaign.trench(tutorial_level), TutorialCampaign.level(tutorial_level),
		TutorialCampaign.belt(tutorial_level))


func _begin(new_seed: int, graph: TrenchGraph, level: LevelConfig, belt: Array[String]) -> void:
	seed_value = new_seed
	run = RunLoop.new(graph, level, seed_value)
	run.state.starting_belt = belt
	if planner == null:
		planner = TurnPlanner.new(run.resolver)
	else:
		planner.bind(run.resolver)
	last_dive = null
	run.begin_dive()
	_show(SCREEN_DIVING, false)
	tutorial.begin_level()


## The next level: the next lesson after a won one, the same lesson again after a
## lost one, and a normal level once the lessons are over (or were skipped).
func new_run() -> void:
	if is_tutorial and not tutorial.skipped:
		if not won():
			start_tutorial(tutorial_level)
			return
		if tutorial_level < TutorialCampaign.LEVEL_COUNT:
			start_tutorial(tutorial_level + 1)
			return
		restart(seed_value + 1)
		return
	start_free_level(seed_value + 1, 0 if is_tutorial else level_index + 1)


## Text for the result screen's button.
func result_label() -> String:
	if is_tutorial and not tutorial.skipped:
		if not won():
			return "RETRY LESSON >>"
		if tutorial_level < TutorialCampaign.LEVEL_COUNT:
			return "NEXT LESSON >>"
	return "NEW LEVEL >>"


func resolver() -> TurnResolver:
	return run.resolver


func won() -> bool:
	return run.phase == RunLoop.Phase.WON


# --- diving ---------------------------------------------------------------------

func tap_card(slot: int) -> TurnReport:
	return _committed(planner.tap_card(slot))


func tap_flush(slot: int = ConveyorState.BATTERY_FLUSH_SLOT) -> TurnReport:
	return _committed(planner.tap_flush(slot))


func tap_destination(destination: TurnPlanner.Destination) -> TurnReport:
	return _committed(planner.tap_destination(destination))


func confirm() -> TurnReport:
	return _committed(planner.confirm())


## Ends the dive (banking or dropping the loot, collapsing the trench) once the
## diver has surfaced or blacked out. Called after every committed turn.
func finish_dive_if_over() -> void:
	if screen != SCREEN_DIVING or not run.resolver.is_over():
		return
	var carried_points := run.resolver.carried_points()
	var banked_before := run.state.research_points
	run.end_dive()
	var summary := DiveSummary.new()
	summary.outcome = run.last_outcome
	summary.points_banked = run.state.research_points - banked_before
	summary.points_lost = carried_points if run.last_outcome == TurnResolver.OUTCOME_BLACKOUT else 0
	last_dive = summary
	planner.clear()
	_show_after_dive()


# --- intermission -----------------------------------------------------------------

func has_draft() -> bool:
	return run.phase == RunLoop.Phase.DRAFT


## Picks one of the three Reward Cards; the next dive (or the result) follows.
func choose_reward(index: int) -> bool:
	if screen != SCREEN_INTERMISSION or not run.choose_reward(index):
		return false
	if run.phase == RunLoop.Phase.BETWEEN:
		return continue_from_intermission()
	_show_after_dive()
	return true


## After a blackout there is no draft: just start the next dive.
func continue_from_intermission() -> bool:
	if screen != SCREEN_INTERMISSION or has_draft() or not run.begin_dive():
		return false
	planner.clear()
	_show(SCREEN_DIVING)
	return true


# --- gadget offers ------------------------------------------------------------------

func pending_offer() -> Array[String]:
	return run.state.hand.current_offer()


func choose_offer(keep: Array[int], discard_from_hand: Array[int] = []) -> bool:
	var had_gadgets := not run.state.hand.gadgets.is_empty()
	var chosen := run.state.hand.choose(keep, discard_from_hand)
	if chosen and not had_gadgets and not run.state.hand.gadgets.is_empty():
		tutorial.on_gadget_gained()
	return chosen


# --- internals ------------------------------------------------------------------------

func _show_after_dive() -> void:
	match run.phase:
		RunLoop.Phase.WON, RunLoop.Phase.LOST:
			if run.phase == RunLoop.Phase.WON and is_tutorial and progress != null:
				progress.mark_level_done(tutorial_level)
			_show(SCREEN_RESULT)
		_:
			_show(SCREEN_INTERMISSION)


func _committed(report: TurnReport) -> TurnReport:
	if report == null:
		return null
	turn_resolved.emit(report, FeedbackCues.for_turn(planner.last_action, report, planner.last_depth_before))
	if report.legal:
		finish_dive_if_over()
		tutorial.on_turn(report)
	return report


func _show(next_screen: int, notify_coach: bool = true) -> void:
	screen = next_screen
	screen_changed.emit(next_screen)
	if notify_coach:
		tutorial.on_screen(next_screen)
