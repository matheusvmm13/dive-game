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
var is_tutorial: bool = false
var tutorial: TutorialCoach
var run: RunLoop
var planner: TurnPlanner
var screen: int = SCREEN_DIVING
var last_dive: DiveSummary = null


func _init(initial_seed: int = 0, progress: TutorialProgress = null) -> void:
	tutorial = TutorialCoach.new(self, progress)
	restart(initial_seed)


func restart(new_seed: int) -> void:
	is_tutorial = false
	_begin(new_seed, TrenchGenerator.generate(new_seed), LevelConfig.for_seed(new_seed))


## The scripted first level: a hand-placed trench and a three-card first belt, with
## the coach walking the player through it.
func start_tutorial() -> void:
	is_tutorial = true
	_begin(TutorialLevel.SEED, TutorialLevel.trench(), TutorialLevel.level())


func _begin(new_seed: int, graph: TrenchGraph, level: LevelConfig) -> void:
	seed_value = new_seed
	run = RunLoop.new(graph, level, seed_value)
	if is_tutorial:
		run.state.starting_belt = TutorialLevel.BELT.duplicate()
	if planner == null:
		planner = TurnPlanner.new(run.resolver)
	else:
		planner.bind(run.resolver)
	last_dive = null
	run.begin_dive()
	_show(SCREEN_DIVING)
	tutorial.begin_level()


## A fresh level on the next seed (the result screen's "new run").
func new_run() -> void:
	restart(seed_value + 1)


func resolver() -> TurnResolver:
	return run.resolver


func won() -> bool:
	return run.phase == RunLoop.Phase.WON


# --- diving ---------------------------------------------------------------------

func tap_card(slot: int) -> TurnReport:
	return _committed(planner.tap_card(slot))


func tap_flush() -> TurnReport:
	return _committed(planner.tap_flush())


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
	return run.state.hand.choose(keep, discard_from_hand)


# --- internals ------------------------------------------------------------------------

func _show_after_dive() -> void:
	match run.phase:
		RunLoop.Phase.WON, RunLoop.Phase.LOST:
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


func _show(next_screen: int) -> void:
	screen = next_screen
	screen_changed.emit(next_screen)
	tutorial.on_screen(next_screen)
