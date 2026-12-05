class_name DemoBot
extends RefCounted

## A scripted player for demos, end-to-end tests and the balance sweep. It uses only what a
## player's taps reach: select a card (the preview appears), then commit. `plan`
## does the selecting and `commit` the committing, so a demo can pause between
## them and show the highlights.
##
## The policy is the reference bot of GDD section 10.3, rules B1 to B14. The careful bot
## (depth cap 6 on every dive) is the default; the reckless bot raises the cap with
## `depth_cap_base` 5 and `depth_cap_step` 3. The bot never looks at a hidden relic's real tier:
## it plays the most likely tier of the zone (B11).

const STUCK := "stuck"
const DONE := "done"

const MAX_STALLED_STEPS := 4
const RETURN_MARGIN := 5
const ROWS_PER_TURN_HOME := 2.0
const MAX_DIVE_TURNS := 40

## Tuning knobs. The defaults are the careful bot (B1: never deeper than depth 6);
## depth_cap_base 5 with depth_cap_step 3 is the reckless bot (B2).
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
		var grab := _plan_salvage(dive)
		if grab != "":
			return grab
	if dive.turn_number == 1 and not session.planner.has_selection():
		var scan := _plan_card(ConveyorState.ID_SONAR, "sonar scan")
		if scan != "":
			return scan
	var down := _plan_move(true)
	return down if down != "" else _plan_recovery(dive)


## B14: in step 2, when O2 is at or below the turnaround threshold, play Spare Tank, or Thermal
## Siphon when on or next to a vent.
func _prepare() -> void:
	var planner := session.planner
	planner.clear()
	var dive := session.resolver()
	if dive.depth == 0 or dive.o2 > _turnaround_o2(dive):
		return
	var hand := session.run.state.hand
	if hand.has(Tools.THERMAL_SIPHON) and _vent_nearby(dive):
		planner.toggle_tool(Tools.THERMAL_SIPHON)
	elif hand.has(Tools.SPARE_TANK):
		planner.toggle_tool(Tools.SPARE_TANK)


func _vent_nearby(dive: TurnResolver) -> bool:
	var here := dive.current_tile()
	if here != null and here.has_vent:
		return true
	return dive.adjacent_tiles().any(func(tile: TrenchTile) -> bool: return tile.has_vent)


func _plan_recovery(dive: TurnResolver) -> String:
	if dive.o2 <= 14:
		var breathe := _plan_card(ConveyorState.ID_REBREATHER, "breathe")
		if breathe != "":
			return breathe
	for slot in range(ConveyorState.power_cell_slot(), ConveyorState.FIRST_FLUSH_SLOT - 1, -1):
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


## B5 and B11: Salvage with the fewest Power Cells that lift the relic. A hidden relic is
## lifted only when the strength covers the most likely tier of its zone; a shown tier
## (Sonar, Lost Loot) needs the shown tier.
func _plan_salvage(dive: TurnResolver) -> String:
	var tile := dive.current_tile()
	var needed := tile.highest_dots() if (tile.revealed or tile.is_lost_loot) else likely_tier(dive.depth)
	var slot := dive.conveyor.slots.find(ConveyorState.ID_SALVAGE) + 1
	if slot == 0:
		return ""
	for spend in range(0, mini(ConveyorState.BASE_MAX_POWER_CELLS, dive.conveyor.power_cells) + 1):
		if SalvageCard.reach(dive, dive.conveyor.effective_strength(slot, spend)) < needed:
			continue
		_select(slot)
		session.planner.set_power_cells(spend)
		if session.planner.is_confirmable():
			return _arm(session.confirm, "grab loot")
	return ""


## The tier a hidden relic most likely has at `depth`: the heaviest weight of its zone in
## zone_odds, a tie going to the higher tier (B11).
static func likely_tier(depth: int) -> int:
	for zone in RelicSource.content.zones:
		if depth < zone.depth_from or depth > zone.depth_to:
			continue
		var best := 1
		var best_weight := -1.0
		for index in zone.tier_weights.size():
			if zone.tier_weights[index] >= best_weight:
				best_weight = zone.tier_weights[index]
				best = index + 1
		return best
	return 1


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


## B7. Going down: depth + 12 x dots of the relic on the tile - 0.5 x Power Cells spent; a
## hidden relic counts as its zone's likely tier. Deeper than the cap: -500. A red
## (blackout) preview: -1000 more. Going home: the shallowest end.
func _score(destination: TurnPlanner.Destination, down: bool, dive: TurnResolver, spend: int) -> float:
	var danger := -1000.0 if destination.highlight == PreviewHighlights.FATAL else 0.0
	var thrift := -spend * 0.5
	if not down:
		return danger + thrift - destination.depth * 10.0
	if destination.depth > _depth_cap():
		return -500.0 + danger
	var tile := dive.trench.tile_at(destination.depth)
	var dots := 0
	if tile != null and not tile.treasures.is_empty():
		dots = tile.highest_dots() if (tile.revealed or tile.is_lost_loot) else likely_tier(destination.depth)
	return danger + thrift + 12.0 * dots + destination.depth


## B4: head home at the turnaround threshold, at the depth cap, with a full backpack, or
## after 40 turns.
func _heading_home(dive: TurnResolver) -> bool:
	return dive.o2 <= _turnaround_o2(dive) \
		or dive.depth >= _depth_cap() or not dive.backpack_has_room() \
		or dive.turn_number >= MAX_DIVE_TURNS


## `ceil(depth / 2) x next drain + 5`, plus the oxygen of every Toxic Pocket on the way up.
func _turnaround_o2(dive: TurnResolver) -> int:
	return ceili(dive.depth / rows_per_turn_home) * dive.next_turn_drain() + return_margin + _toxic_oxygen_above(dive)


func _toxic_oxygen_above(dive: TurnResolver) -> int:
	var pockets := 0
	for depth in range(1, dive.depth):
		var tile := dive.trench.tile_at(depth)
		if tile != null and tile.has_toxic_pocket:
			pockets += 1
	return pockets * TurnResolver.TOXIC_OXYGEN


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

## B9 and B12: archive the most valuable relics until the stratum is on pace (the whole quota on
## the last dive), scrap the rest lowest points first, and pick each tray by B13.
func _press() -> void:
	var bench := session.bench()
	var state := session.run.state
	var target := ceili(float(state.level.quota) * state.dive_number / maxf(state.level.dives, 1))
	var order: Array[int] = []
	for i in bench.relic_count():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool: return bench.relics[a].points > bench.relics[b].points)
	var total := state.archive_points
	var scrap: Array[int] = []
	for i in order:
		if total < target:
			bench.bank(i)
			total += bench.relics[i].points
		else:
			scrap.append(i)
	scrap.reverse()
	for i in scrap:
		bench.melt(i)
		_pick_best(bench, i)
	session.confirm_workbench()


## B13: the relic's affinity tool, then a Level II upgrade, then +3 Max O2, then +1 Power Cell
## Slot, then any other tool.
func _pick_best(bench: SortingBench, relic: int) -> void:
	var options := bench.tray(relic)
	var affinity := String(bench.relics[relic].affinity)
	var ranked: Array[int] = []
	for i in options.size():
		ranked.append(i)
	ranked.sort_custom(func(a: int, b: int) -> bool: return _tray_rank(options[a], affinity) < _tray_rank(options[b], affinity))
	for option in ranked:
		if bench.pick(relic, option):
			return


static func _tray_rank(card: RewardCard, affinity: String) -> int:
	match card.kind:
		RewardCard.Kind.GADGET:
			return 0 if card.id == affinity else 4
		RewardCard.Kind.UPGRADE:
			return 1
		RewardCard.Kind.SUIT_O2:
			return 2
		RewardCard.Kind.SUIT_POWER_CELL:
			return 3
	return 5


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
