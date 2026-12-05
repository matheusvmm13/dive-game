class_name RunSession
extends RefCounted

## One level as the UI sees it: the run loop, the planner for the current dive, and
## which screen is showing. Scenes call these methods and read the models; the
## rules all stay in src/core. The legacy name is GameSession (a subclass).

signal turn_resolved(report: TurnReport, cues: Array[int])
signal screen_changed(screen: int)

const SCREEN_DIVING := RunFlow.LEGACY_DIVING
const SCREEN_INTERMISSION := RunFlow.LEGACY_INTERMISSION
const SCREEN_RESULT := RunFlow.LEGACY_RESULT
const SCREEN_WORKBENCH := RunFlow.LEGACY_BENCH


## How the last dive ended, for the banner on the intermission screen.
class DiveSummary:
	var outcome: String
	## Archive Points the dive's relics were worth when it surfaced.
	var points_hauled: int
	## Points actually banked once the Salvage Press was confirmed.
	var points_banked: int
	var relics_melted: int
	## Points and relics left in the Ruin Stack by a blackout.
	var points_lost: int
	var relics_lost: int


var seed_value: int = 0
## Which free level this session is on (0 is the first); picks the dive count and quota.
var level_index: int = 0
## 0 for a normal level, otherwise which scripted lesson (1..TutorialCampaign.LEVEL_COUNT).
var tutorial_level: int = 0
var is_tutorial: bool:
	get:
		return tutorial_level > 0
## The painted level being played (Lesson 1, or a level scene previewed from the
## editor); null for every other level. Supplies hand-placed walls and backdrop layers.
var level_data: LevelData = null
var progress: TutorialProgress
var tutorial: TutorialCoach
var run: RunLoop
var planner: TurnPlanner
var flow := RunFlow.new()
var screen: int = SCREEN_DIVING
var last_dive: DiveSummary = null
## The order slip shown before dive one, and the gold slam at a Salvage Press Confirm.
var brief := LevelBrief.new()
var ledger_snap := LedgerSnap.new()
## Which melted relic's tray the bench shows (-1: none).
var bench_focus: int = -1
## Totals for the end-of-level screen.
var level_melted: int = 0
var level_lost_points: int = 0
## Empty until a caller sets a directory. Tests pass a temp folder. The game
## passes `user://` (S2-11). Unset means no write, so other tests never touch user://.
var save_store: SaveStore = null
var _dive_snapshot: Dictionary = {}
var _save_previous: String = ""


func _init(initial_seed: int = 0, store: TutorialProgress = null) -> void:
	ContentLoader.ensure()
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
	level_data = null
	var level := StratumConfig.for_level(index)
	_begin(new_seed, TrenchGenerator.generate(new_seed, level.depth), level, [] as Array[String])


## One of the scripted lessons: a hand-placed trench, maybe a short first belt, and
## the coach walking the player through it.
func start_tutorial(lesson: int = 1) -> void:
	tutorial_level = clampi(lesson, 1, TutorialCampaign.LEVEL_COUNT)
	level_data = LevelCatalog.lesson(tutorial_level)
	if level_data != null and level_data.problems().is_empty():
		_begin(tutorial_level - 1, level_data.to_graph(), level_data.to_config(), level_data.belt_ids())
		return
	level_data = null
	_begin(tutorial_level - 1, TutorialCampaign.trench(tutorial_level), TutorialCampaign.level(tutorial_level),
		TutorialCampaign.belt(tutorial_level))


## Stratum 1 of a five-stratum run. The legacy shell uses this until the Title exists.
func start_stratum_run(new_seed: int) -> void:
	start_stratum(new_seed, 1)


## Stratum `stratum_number` (1-5) on its own, from a fresh state: the balance sweep and the
## tests play each stratum like this.
func start_stratum(new_seed: int, stratum_number: int) -> void:
	tutorial_level = 0
	level_index = 0
	level_data = null
	var level := Strata.at(stratum_number)
	_begin(new_seed, Strata.trench_for(new_seed, stratum_number), level, [] as Array[String])


## A painted level scene played as a plain level (no coach), for trying a level out.
func start_authored(data: LevelData) -> void:
	tutorial_level = 0
	level_index = 0
	level_data = data
	_begin(0, data.to_graph(), data.to_config(), data.belt_ids())


func _begin(new_seed: int, graph: TrenchGraph, level: StratumConfig, belt: Array[String]) -> void:
	seed_value = new_seed
	run = RunLoop.new(graph, level, seed_value)
	run.state.starting_belt = belt
	run.state.training = tutorial_level > 0
	if level.index >= 1 and not run.state.training:
		run.state.run_seed = new_seed
		run.state.begin_stratum(level.index)
	if planner == null:
		planner = TurnPlanner.new(run.resolver)
	else:
		planner.bind(run.resolver)
	last_dive = null
	ledger_snap.reset(0)
	bench_focus = -1
	level_melted = 0
	level_lost_points = 0
	run.begin_dive()
	brief.show_for(graph.length(), level)
	_show(SCREEN_DIVING, false)
	tutorial.begin_level()
	_save_point("dive_start")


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
	if run.state.stratum_index >= 1:
		if run.run_over or not won():
			start_stratum_run(seed_value + 1)
			return
		if run.advance_stratum():
			_start_next_dive()
			return
		start_stratum_run(seed_value + 1)
		return
	start_free_level(seed_value + 1, 0 if is_tutorial else level_index + 1)


## The same level again from the start (same seed, same lesson). Only offered after
## a loss.
func retry_level() -> void:
	if is_tutorial:
		start_tutorial(tutorial_level)
	elif level_data != null:
		start_authored(level_data)
	else:
		start_free_level(seed_value, level_index)


## Text for the result screen's button.
func result_label() -> String:
	if is_tutorial and not tutorial.skipped:
		if not won():
			return "RETRY LESSON >>"
		if tutorial_level < TutorialCampaign.LEVEL_COUNT:
			return "NEXT LESSON >>"
	if run.state.stratum_index >= 1 and (won() or run.run_over):
		if run.run_over or not won():
			return "NEW RUN >>"
		return "NEXT STRATUM >>"
	return "NEW LEVEL >>"


func resolver() -> TurnResolver:
	return run.resolver


func won() -> bool:
	return run.phase == RunLoop.Phase.WON


# --- diving ---------------------------------------------------------------------

func tap_card(slot: int) -> TurnReport:
	return _committed(planner.tap_card(slot))


func tap_flush(slot: int = ConveyorState.POWER_CELL_FLUSH_SLOT) -> TurnReport:
	return _committed(planner.tap_flush(slot))


func tap_destination(destination: TurnPlanner.Destination) -> TurnReport:
	return _committed(planner.tap_destination(destination))


func confirm() -> TurnReport:
	return _committed(planner.confirm())


## Ends the dive once the diver has surfaced or blacked out; called after every
## committed turn. A safe return with relics opens the Salvage Press, a blackout
## drops them in the Ruin Stack, and the collapse follows either way.
func finish_dive_if_over() -> void:
	if screen != SCREEN_DIVING or not run.resolver.is_over():
		return
	var carried_points := run.resolver.carried_points()
	var carried_count := run.resolver.carried.size()
	run.end_dive()
	var summary := DiveSummary.new()
	summary.outcome = run.last_outcome
	summary.points_hauled = run.last_dive_points
	summary.points_banked = run.last_banked_points
	summary.relics_melted = run.last_melted_count
	if run.last_outcome == TurnResolver.OUTCOME_BLACKOUT:
		summary.points_lost = carried_points
		summary.relics_lost = carried_count
		level_lost_points += carried_points
	last_dive = summary
	planner.clear()
	_show_after_dive()


# --- salvage press ------------------------------------------------------------------

func has_bench() -> bool:
	return run.phase == RunLoop.Phase.WORKBENCH


func bench() -> SortingBench:
	return run.bench


func bank_relic(index: int) -> bool:
	if not has_bench() or not run.bench.bank(index):
		return false
	if bench_focus == index:
		bench_focus = -1
	return true


func melt_relic(index: int) -> bool:
	if not has_bench() or not run.bench.melt(index):
		return false
	bench_focus = index
	return true


## Banks every relic that has no choice yet (a convenience for big piles).
func bank_undecided() -> void:
	if not has_bench():
		return
	for i in run.bench.relic_count():
		if run.bench.choice_of(i) == SortingBench.Choice.UNDECIDED:
			run.bench.bank(i)


func pick_melt(index: int, option: int) -> bool:
	return has_bench() and run.bench.pick(index, option)


## Confirms the press: banked relics score, melted ones become their picks, then the
## next dive starts (or the level ends).
func confirm_workbench() -> bool:
	if not has_bench():
		return false
	var gold_before := run.state.archive_points
	if not run.confirm_workbench():
		return false
	var gold_after := run.state.archive_points
	if gold_after > gold_before:
		var quota := run.state.level.quota
		ledger_snap.begin(gold_before, gold_after, gold_before < quota and gold_after >= quota)
	last_dive.points_banked = run.last_banked_points
	last_dive.relics_melted = run.last_melted_count
	level_melted += run.last_melted_count
	bench_focus = -1
	## Confirm leaves the bench in the same moment the next save is written.
	## That save carries previous_point bench_confirm.
	_save_previous = "bench_confirm"
	if run.phase == RunLoop.Phase.BETWEEN:
		var started := _start_next_dive()
		if not started:
			_save_previous = ""
		return started
	_show_after_dive()
	return true


# --- intermission -----------------------------------------------------------------

## After a blackout (or an empty-handed surfacing): just start the next dive.
func continue_from_intermission() -> bool:
	if screen != SCREEN_INTERMISSION:
		return false
	return _start_next_dive()


# --- tool offers ------------------------------------------------------------------

func pending_offer() -> Array[String]:
	return run.state.hand.current_offer()


func choose_offer(keep: Array[int], discard_from_hand: Array[int] = []) -> bool:
	var had_tools := not run.state.hand.tools.is_empty()
	var chosen := run.state.hand.choose(keep, discard_from_hand)
	if chosen and not had_tools and not run.state.hand.tools.is_empty():
		tutorial.on_tool_gained()
	return chosen


# --- internals ------------------------------------------------------------------------

func _start_next_dive() -> bool:
	if not run.begin_dive():
		return false
	planner.clear()
	_show(SCREEN_DIVING)
	_save_point("dive_start")
	return true


func _show_after_dive() -> void:
	if run.phase == RunLoop.Phase.WON and is_tutorial and progress != null:
		progress.mark_level_done(tutorial_level)
	flow.apply_phase(run.phase, run.state.stratum_index)
	screen = flow.screen
	screen_changed.emit(screen)
	tutorial.on_screen(screen)
	_save_after_phase()


func use_save_dir(directory: String, capture: bool = true) -> void:
	save_store = SaveStore.new(directory)
	if capture and screen == SCREEN_DIVING and run != null and run.phase == RunLoop.Phase.DIVING:
		_save_point("dive_start")


## Writes the dive-start snapshot. Turns played in the open dive are not stored.
func quit_dive() -> bool:
	if save_store == null:
		return false
	if _dive_snapshot.is_empty():
		_save_point("dive_start")
	var payload: Dictionary = _dive_snapshot.duplicate(true)
	payload["point"] = "quit"
	return save_store.write_document("run", payload)


## Replaces this session's loop with the run file. A quit file restores the dive start.
func load_run() -> bool:
	if save_store == null:
		return false
	var loaded := save_store.read_document("run")
	if not loaded["ok"]:
		return false
	var data: Dictionary = loaded["data"]
	var loop := RunSave.build(data)
	if loop == null:
		return false
	run = loop
	seed_value = int(data.get("seed", 0))
	level_index = int(data.get("level_index", 0))
	tutorial_level = int(data.get("training_lesson", 0))
	planner.bind(run.resolver)
	_dive_snapshot = data.duplicate(true)
	var point := String(data.get("point", ""))
	if point == "quit":
		_dive_snapshot["point"] = "dive_start"
	if point == "bench":
		_show(SCREEN_WORKBENCH)
	elif point == "stratum_end":
		_show(SCREEN_RESULT)
	else:
		_show(SCREEN_DIVING)
	return true


func _save_meta() -> Dictionary:
	return {
		"seed": seed_value,
		"level_index": level_index,
		"training_lesson": tutorial_level,
	}


func _save_point(point: String) -> void:
	if save_store == null or run == null:
		return
	var payload := RunSave.capture(run, point, _save_meta())
	if point == "dive_start":
		_dive_snapshot = payload.duplicate(true)
	if _save_previous != "":
		payload["previous_point"] = _save_previous
		_save_previous = ""
	save_store.write_document("run", payload)


func _save_after_phase() -> void:
	if save_store == null:
		return
	if run.phase == RunLoop.Phase.WORKBENCH:
		_save_point("bench")
	elif run.phase == RunLoop.Phase.WON or run.phase == RunLoop.Phase.LOST:
		_save_point("stratum_end")
		if run.run_over:
			save_store.remove_document("run")


func _committed(report: TurnReport) -> TurnReport:
	if report == null:
		return null
	turn_resolved.emit(report, FeedbackCues.for_turn(planner.last_action, report, planner.last_depth_before))
	if report.legal:
		finish_dive_if_over()
		tutorial.on_turn(report)
	return report


func _show(next_screen: int, notify_coach: bool = true) -> void:
	flow.show_legacy(next_screen)
	screen = flow.screen
	screen_changed.emit(screen)
	if notify_coach:
		tutorial.on_screen(screen)
