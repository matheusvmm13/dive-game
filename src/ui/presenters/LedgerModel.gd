class_name LedgerModel
extends RefCounted

## The numbers behind the Brass Ledger Gauge, the diegetic quota meter. Gold is what is
## banked; the ghost is what the backpack (or the Salvage Press's pending Banks) could
## add. A carried relic whose points are known adds them exactly; one that is not adds
## its tier's whole point range, drawn as a hatched stretch ending in a "?". Pace ticks
## cut the quota into one equal slice per dive, pips mark the dives, and the last dive
## warns while the bar cannot fill. Scene-free, so every state is testable.

enum Pip { USED, CURRENT, LEFT }

var banked: int = 0
var quota: int = 1
## Exact points of the ghost (carried relics whose points are known).
var ghost_known: int = 0
## Carried relics whose points are not known, and the whole ghost's range.
var unknown_count: int = 0
var ghost_min: int = 0
var ghost_max: int = 0
var pips: Array[int] = []
var pace_ticks: Array[int] = []
var last_dive_warning: bool = false
var quota_met_stamp: bool = false
var label: String = ""

## While a Confirm slam plays: the gold to draw (instead of `banked`), the flash and
## how far the QUOTA MET stamp has landed. -1 / 0 / -1 when no slam is on screen.
var shown_banked: float = -1.0
var snap_flash: float = 0.0
var snap_stamp: float = -1.0

var has_ghost: bool:
	get:
		return ghost_max > 0
var ghost_is_range: bool:
	get:
		return unknown_count > 0


## The dive HUD: gold plus the backpack's ghost, pips for the dive in progress, and the
## last-dive warning.
static func for_dive(session: GameSession) -> LedgerModel:
	var model := _base(session)
	var state := session.run.state
	for treasure in session.resolver().carried:
		if treasure.known:
			model.ghost_known += treasure.points
			model.ghost_min += treasure.points
			model.ghost_max += treasure.points
		else:
			model.unknown_count += 1
			model.ghost_min += Treasure.POINT_RANGES[treasure.dots].x
			model.ghost_max += Treasure.POINT_RANGES[treasure.dots].y
	model.pips = _pips(state, state.dive_active)
	model.last_dive_warning = state.dive_active and state.dive_number >= state.level.dives \
		and model.banked + model.ghost_min < model.quota
	model._finish()
	return model


## The Salvage Press: gold plus the Banks chosen so far, all exact.
static func for_press(session: GameSession) -> LedgerModel:
	var model := _base(session)
	var bench := session.workbench()
	if bench != null:
		model.ghost_known = bench.banked_points()
		model.ghost_min = model.ghost_known
		model.ghost_max = model.ghost_known
	model.pips = _pips(session.run.state, false)
	model._finish()
	return model


## The blackout continue and result screens: gold only.
static func for_level(session: GameSession) -> LedgerModel:
	var model := _base(session)
	model.pips = _pips(session.run.state, false)
	model.quota_met_stamp = session.ledger_snap.crossed and session.won()
	model._finish()
	return model


## Quota points at which each dive's share is done: 27 over 3 dives is 9 and 18.
static func pace_ticks_for(quota: int, dives: int) -> Array[int]:
	var ticks: Array[int] = []
	for i in range(1, dives):
		ticks.append(ceili(float(quota) * i / dives))
	return ticks


static func label_for(banked_points: int, known_points: int, unknown: int, quota_points: int) -> String:
	var gold := "%d" % banked_points if known_points == 0 else "%d+%d" % [banked_points, known_points]
	if unknown > 0:
		return "%s/?/%d" % [gold, quota_points]
	return "%s/%d" % [gold, quota_points]


## Draws this model through a frame of the Confirm slam.
func with_snap(frame: LedgerSnap.Frame) -> LedgerModel:
	if not frame.active:
		return self
	shown_banked = frame.points
	snap_flash = frame.flash
	snap_stamp = frame.stamp
	return self


## The gold as drawn: the slam's value while one plays, else what is banked.
func gold_points() -> float:
	return shown_banked if shown_banked >= 0.0 else float(banked)


## 0 to 1: the QUOTA MET stamp. During a slam it lands with the animation; otherwise
## it is simply on the bar for the level that met the quota.
func stamp_alpha() -> float:
	if snap_stamp >= 0.0:
		return snap_stamp if quota_met_stamp else 0.0
	return 1.0 if quota_met_stamp else 0.0


func gold_share() -> float:
	return _share(gold_points())


## Where the ghost is certain to reach (gold plus the lowest the carried relics can be).
func min_share() -> float:
	return _share(banked + ghost_min)


## Where the ghost could reach at the most.
func ghost_share() -> float:
	return _share(banked + ghost_max)


func _share(points: float) -> float:
	return clampf(points / maxf(quota, 1.0), 0.0, 1.0)


static func _base(session: GameSession) -> LedgerModel:
	var model := LedgerModel.new()
	model.banked = session.run.state.research_points
	model.quota = session.run.state.level.quota
	model.pace_ticks = pace_ticks_for(model.quota, session.run.state.level.dives)
	return model


static func _pips(state: RunState, diving: bool) -> Array[int]:
	var found: Array[int] = []
	for i in state.level.dives:
		if diving and i == state.dive_number - 1:
			found.append(Pip.CURRENT)
		elif i < (state.dive_number - 1 if diving else state.dive_number):
			found.append(Pip.USED)
		else:
			found.append(Pip.LEFT)
	return found


func _finish() -> void:
	label = label_for(banked, ghost_known, unknown_count, quota)
