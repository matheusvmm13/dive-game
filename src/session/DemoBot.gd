class_name DemoBot
extends RefCounted

## A scripted player for demos and end-to-end tests. It uses only what a
## player's taps reach: select a card (the preview appears), then commit. `plan`
## does the selecting and `commit` the committing, so a demo can pause between
## them and show the highlights.

const STUCK := "stuck"
const DONE := "done"

const MAX_STALLED_STEPS := 4
const RETURN_MARGIN := 5
const ROWS_PER_TURN_HOME := 2.0
const MAX_DIVE_TURNS := 40

## Tuning knobs. The defaults are the careful player the balance sweep calibrated the
## quotas against (never deeper than depth 6); depth_cap_base 5 with depth_cap_step 3
## is the reckless novice that blacks out far more often.
var depth_cap_base: int = 6
var depth_cap_step: int = 0
var return_margin: int = RETURN_MARGIN
var rows_per_turn_home: float = ROWS_PER_TURN_HOME

var session: RunSession

var _pending := Callable()
var _label: String = ""
var _stalled: int = 0


func _init(game: RunSession) -> void:
	session = game


func step() -> String:
	var label := plan()
	if label == DONE or label == STUCK:
		return label
	return commit()


## Selects what the bot wants to do next and returns a short description.
func plan() -> String:
	_pending = Callable()
	match session.screen:
		RunSession.SCREEN_RESULT:
			if session.run.state.stratum_index >= 1 and session.won() and not session.run.run_over:
				return _arm(session.new_run, "next stratum")
			return DONE
		RunSession.SCREEN_WORKBENCH:
			return _arm(_press, "press")
		RunSession.SCREEN_INTERMISSION:
			return _arm(session.continue_from_intermission, "continue")
	if session.run.state.hand.has_pending_offer():
		return _arm(_take_offer, "take tools")
	return _plan_dive()


func commit() -> String:
	if not _pending.is_valid():
		return STUCK
	var before := _progress()
	_pending.call()
	_pending = Callable()
	_stalled = _stalled + 1 if _progress() == before else 0
	return STUCK if _stalled >= MAX_STALLED_STEPS else _label


# --- the dive -------------------------------------------------------------------

func _plan_dive() -> String:
	var dive := session.resolver()
	_prepare()
	if dive.depth == 0:
		return _plan_move(true)
	if _heading_home(dive):
		var home := _plan_move(false)
		return home if home != "" else _plan_recovery(dive)
	if _loot_underfoot(dive):
		var grab := _plan_card(ConveyorState.ID_SALVAGE, "grab loot")
		if grab != "":
			return grab
	if dive.turn_number == 1 and not session.planner.has_selection():
		var scan := _plan_card(ConveyorState.ID_SONAR, "sonar scan")
		if scan != "":
			return scan
	var down := _plan_move(true)
	return down if down != "" else _plan_recovery(dive)


func _prepare() -> void:
	var planner := session.planner
	planner.clear()
	var dive := session.resolver()
	if dive.o2 <= 8 and session.run.state.hand.has(Tools.SPARE_TANK):
		planner.toggle_tool(Tools.SPARE_TANK)


func _plan_recovery(dive: TurnResolver) -> String:
	if dive.o2 <= 14:
		var breathe := _plan_card(ConveyorState.ID_REBREATHER, "breathe")
		if breathe != "":
			return breathe
	for slot in [ConveyorState.POWER_CELL_FLUSH_SLOT, 4, 3]:
		session.planner.tap_flush(slot)
		if session.planner.is_confirmable():
			return _arm(session.confirm, "flush" if ConveyorState.earns_power_cell(slot) else "cycle")
	for card_id in [ConveyorState.ID_REBREATHER, ConveyorState.ID_SONAR]:
		var filler := _plan_card(card_id, "pass")
		if filler != "":
			return filler
	return STUCK


## A non-targeted card: select it and commit on the second tap.
func _plan_card(card_id: String, label: String) -> String:
	var dive := session.resolver()
	var slot := dive.conveyor.slots.find(card_id) + 1
	for spend in range(0, mini(ConveyorState.BASE_MAX_POWER_CELLS, dive.conveyor.power_cells) + 1):
		_select(slot)
		session.planner.set_power_cells(spend)
		if session.planner.is_confirmable():
			return _arm(session.confirm, label)
	return ""


## Looks at every Propellers / Tow Cable the conveyor holds and picks the best
## destination for going down (towards loot) or home.
func _plan_move(down: bool) -> String:
	var dive := session.resolver()
	var best_slot := 0
	var best_spend := 0
	var best: TurnPlanner.Destination = null
	var best_score := -INF
	for slot in range(1, dive.conveyor.slots.size() + 1):
		var card := dive.conveyor.slots[slot - 1]
		if card != ConveyorState.ID_PROPELLERS and (card != ConveyorState.ID_TOW or down):
			continue
		for spend in range(0, mini(ConveyorState.BASE_MAX_POWER_CELLS, dive.conveyor.power_cells) + 1):
			_select(slot)
			session.planner.set_power_cells(spend)
			for destination in session.planner.destinations():
				if destination.report.depth == dive.depth:
					continue
				var score := _score(destination, down, dive, spend)
				if score > best_score:
					best_score = score
					best = destination
					best_slot = slot
					best_spend = spend
	if best == null:
		return ""
	_select(best_slot)
	session.planner.set_power_cells(best_spend)
	var target := best
	for fresh in session.planner.destinations():
		if fresh.depth == target.depth and fresh.column == target.column:
			session.planner.focus_destination(fresh)
	return _arm(session.confirm, "move to D:%d" % best.depth)


func _score(destination: TurnPlanner.Destination, down: bool, dive: TurnResolver, spend: int) -> float:
	var danger := -1000.0 if destination.highlight == PreviewHighlights.FATAL else 0.0
	var thrift := -spend * 0.5
	if not down:
		return danger + thrift - destination.depth * 10.0
	if destination.depth > _depth_cap():
		return -500.0 + danger - destination.depth
	var tile := dive.trench.tile_at(destination.depth)
	var loot := 0.0
	if tile != null and tile.is_mystery():
		loot = tile.highest_dots() * 3.0
	return danger + thrift + loot * 4.0 + destination.depth


func _heading_home(dive: TurnResolver) -> bool:
	var turns_home := ceili(dive.depth / rows_per_turn_home)
	return dive.o2 <= turns_home * dive.next_turn_drain() + return_margin \
		or dive.depth >= _depth_cap() or not dive.backpack_has_room() \
		or dive.turn_number >= MAX_DIVE_TURNS


func _depth_cap() -> int:
	return depth_cap_base + depth_cap_step * (session.run.state.dive_number - 1)


func _loot_underfoot(dive: TurnResolver) -> bool:
	var tile := dive.current_tile()
	return tile != null and not tile.treasures.is_empty()


func _arm(action: Callable, label: String) -> String:
	_pending = action
	_label = label
	return label


func _select(slot: int) -> void:
	var planner := session.planner
	if planner.slot != slot or planner.flushing:
		planner.tap_card(slot)


# --- the Salvage Press and tool offers -----------------------------------------------------

const REWARD_PRIORITY := [
	RewardCard.Kind.UPGRADE, RewardCard.Kind.SUIT_O2,
	RewardCard.Kind.SUIT_POWER_CELL, RewardCard.Kind.GADGET,
]


## Banks the most valuable relics until the quota is on pace for this dive (all of
## it on the last), melts the surplus for the best option on each tray, and confirms.
func _press() -> void:
	var bench := session.bench()
	var state := session.run.state
	var target := ceili(float(state.level.quota) * state.dive_number / maxf(state.level.dives, 1))
	var order: Array[int] = []
	for i in bench.relic_count():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool: return bench.relics[a].points > bench.relics[b].points)
	var total := state.archive_points
	for i in order:
		if total < target:
			bench.bank(i)
			total += bench.relics[i].points
		else:
			bench.melt(i)
			_pick_best(bench, i)
	session.confirm_workbench()


func _pick_best(bench: SortingBench, relic: int) -> void:
	var options := bench.tray(relic)
	var ranked: Array[int] = []
	for i in options.size():
		ranked.append(i)
	ranked.sort_custom(func(a: int, b: int) -> bool: return REWARD_PRIORITY.find(options[a].kind) < REWARD_PRIORITY.find(options[b].kind))
	for option in ranked:
		if bench.pick(relic, option):
			return


func _take_offer() -> void:
	var hand := session.run.state.hand
	var room := ToolHand.LIMIT - hand.tools.size()
	var keep: Array[int] = []
	for i in mini(mini(hand.current_keep_count(), session.pending_offer().size()), room):
		keep.append(i)
	session.choose_offer(keep)


# --- bookkeeping ------------------------------------------------------------------------

## Anything that changes when the bot achieves something.
func _progress() -> String:
	var dive := session.resolver()
	return "%d|%d|%d|%d|%d|%d|%d|%d" % [session.screen, dive.depth, dive.o2, dive.turn_number,
		session.run.state.dive_number, session.run.state.archive_points,
		session.run.state.hand.tools.size(), session.run.state.hand.pending_offer_count()]
