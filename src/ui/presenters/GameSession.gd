class_name GameSession
extends RefCounted

## One playthrough as the UI sees it: the 3-dive run, the planner for the
## current dive, and which screen is showing. Scenes call these methods and read
## the models; the rules all stay in src/core.

signal turn_resolved(report: TurnReport, cues: Array[int])
signal screen_changed(screen: int)

const SCREEN_DIVING := 0
const SCREEN_SHOP := 1
const SCREEN_RESULT := 2


## How the last dive ended, for the banner on the shop screen.
class DiveSummary:
	var outcome: String
	var points_banked: int
	var points_lost: int


var seed_value: int = 0
var run: RunLoop
var planner: TurnPlanner
var screen: int = SCREEN_DIVING
var last_dive: DiveSummary = null
var shop_offers: Array[String] = []

var _gear_rng := RandomNumberGenerator.new()


func _init(initial_seed: int = 0) -> void:
	restart(initial_seed)


func restart(new_seed: int) -> void:
	seed_value = new_seed
	run = RunLoop.new(TrenchGenerator.generate(seed_value), seed_value)
	if planner == null:
		planner = TurnPlanner.new(run.resolver)
	else:
		planner.bind(run.resolver)
	_gear_rng.seed = seed_value + 1
	last_dive = null
	shop_offers = []
	run.begin_dive()
	_show(SCREEN_DIVING)


## A fresh run on the next seed (the result screen's "new run").
func new_run() -> void:
	restart(seed_value + 1)


func resolver() -> TurnResolver:
	return run.resolver


func final_tier() -> String:
	return run.final_tier()


# --- diving ---------------------------------------------------------------------

func tap_card(slot: int) -> TurnReport:
	return _committed(planner.tap_card(slot))


func tap_recycle(slot: int) -> TurnReport:
	return _committed(planner.tap_recycle(slot))


func tap_destination(destination: TurnPlanner.Destination) -> TurnReport:
	return _committed(planner.tap_destination(destination))


func confirm() -> TurnReport:
	return _committed(planner.confirm())


## Ends the dive (banking or dropping the loot, collapsing the trench) once the
## diver has extracted or blacked out. Called after every committed turn.
func finish_dive_if_over() -> void:
	if screen != SCREEN_DIVING or not (run.resolver.extracted or run.resolver.blacked_out):
		return
	var carried_points := 0
	for treasure in run.resolver.carried:
		carried_points += treasure.points
	var banked_before := run.state.banked_points
	var summary := DiveSummary.new()
	summary.outcome = run.end_dive()
	summary.points_banked = run.state.banked_points - banked_before
	summary.points_lost = carried_points if summary.outcome == TurnResolver.OUTCOME_BLACKOUT else 0
	last_dive = summary
	planner.clear()
	if run.is_complete():
		_show(SCREEN_RESULT)
	else:
		shop_offers = Shop.gear_offers(run.state, _gear_rng)
		_show(SCREEN_SHOP)


# --- intermission -----------------------------------------------------------------

func buy_upgrade(card_id: String) -> bool:
	return screen == SCREEN_SHOP and Shop.upgrade_card(run.state, card_id)


func buy_gear(gear_id: String) -> bool:
	return screen == SCREEN_SHOP and shop_offers.has(gear_id) and Shop.buy_gear(run.state, gear_id)


func continue_from_shop() -> bool:
	if screen != SCREEN_SHOP or not run.begin_dive():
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

func _committed(report: TurnReport) -> TurnReport:
	if report == null:
		return null
	turn_resolved.emit(report, FeedbackCues.for_turn(planner.last_action, report, planner.last_depth_before))
	if report.legal:
		finish_dive_if_over()
	return report


func _show(next_screen: int) -> void:
	screen = next_screen
	screen_changed.emit(next_screen)
