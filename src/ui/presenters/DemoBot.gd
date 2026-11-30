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

var session: GameSession

var _pending := Callable()
var _label: String = ""
var _stalled: int = 0


func _init(game: GameSession) -> void:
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
		GameSession.SCREEN_RESULT:
			return DONE
		GameSession.SCREEN_SHOP:
			return _arm(_shop, "shop")
	if session.run.state.hand.has_pending_offer():
		return _arm(_take_offer, "take gadgets")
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
	if dive.turn_counter == 1 and not session.planner.has_selection():
		var scan := _plan_card(ConveyorState.ID_SONAR, "sonar scan")
		if scan != "":
			return scan
	var down := _plan_move(true)
	return down if down != "" else _plan_recovery(dive)


func _prepare() -> void:
	var planner := session.planner
	planner.clear()
	var dive := session.resolver()
	if dive.o2 <= 8 and session.run.state.hand.has(Gadgets.SPARE_O2_CANISTER):
		planner.toggle_gadget(Gadgets.SPARE_O2_CANISTER)


func _plan_recovery(dive: TurnResolver) -> String:
	if dive.o2 <= 14:
		var breathe := _plan_card(ConveyorState.ID_REBREATHER, "breathe")
		if breathe != "":
			return breathe
	for slot in [5, 4, 3, 2]:
		session.planner.tap_recycle(slot)
		if session.planner.is_confirmable():
			return _arm(session.confirm, "recycle")
	return STUCK


## A non-targeted card: select it and commit on the second tap.
func _plan_card(card_id: String, label: String) -> String:
	var dive := session.resolver()
	var slot := dive.conveyor.slots.find(card_id) + 1
	for spend in range(0, mini(2, dive.conveyor.batteries) + 1):
		_select(slot)
		session.planner.set_batteries(spend)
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
		for spend in range(0, mini(2, dive.conveyor.batteries) + 1):
			_select(slot)
			session.planner.set_batteries(spend)
			for destination in session.planner.destinations():
				var score := _score(destination, down, dive, spend)
				if score > best_score:
					best_score = score
					best = destination
					best_slot = slot
					best_spend = spend
	if best == null:
		return ""
	_select(best_slot)
	session.planner.set_batteries(best_spend)
	var target := best
	return _arm(func(): session.tap_destination(target), "move to D:%d" % best.depth)


func _score(destination: TurnPlanner.Destination, down: bool, dive: TurnResolver, spend: int) -> float:
	var danger := -1000.0 if destination.highlight == PreviewHighlights.FATAL else 0.0
	var thrift := -spend * 0.5
	if not down:
		return danger + thrift - destination.depth * 10.0
	if destination.depth > _depth_cap():
		return -500.0 + danger - destination.depth
	var loot := 0.0
	if destination.flat_index >= 0:
		var tile := dive.trench.flat_tiles()[destination.flat_index]
		for treasure in tile.treasures:
			loot += treasure.points
	return danger + thrift + loot * 4.0 + destination.depth


func _heading_home(dive: TurnResolver) -> bool:
	var turns_home := ceili(dive.depth / ROWS_PER_TURN_HOME)
	return dive.o2 <= turns_home * dive.pending_drain() + RETURN_MARGIN \
		or dive.depth >= _depth_cap() or dive.carried.size() >= 3


func _depth_cap() -> int:
	return 6 + 4 * (session.run.state.dive_number - 1)


func _loot_underfoot(dive: TurnResolver) -> bool:
	var tile := dive.current_tile()
	return tile != null and not tile.treasures.is_empty()


func _arm(action: Callable, label: String) -> String:
	_pending = action
	_label = label
	return label


func _select(slot: int) -> void:
	var planner := session.planner
	if planner.slot != slot or planner.recycling:
		planner.tap_card(slot)


# --- shop and offers ------------------------------------------------------------------

func _shop() -> void:
	for id in [ConveyorState.ID_PROPELLERS, ConveyorState.ID_TOW, ConveyorState.ID_SALVAGE]:
		session.buy_upgrade(id)
	for id in session.shop_offers.duplicate():
		session.buy_gear(id)
	session.continue_from_shop()


func _take_offer() -> void:
	var hand := session.run.state.hand
	var room := GadgetHand.LIMIT - hand.gadgets.size()
	var keep: Array[int] = []
	for i in mini(mini(hand.current_keep_count(), session.pending_offer().size()), room):
		keep.append(i)
	session.choose_offer(keep)


# --- bookkeeping ------------------------------------------------------------------------

## Anything that changes when the bot achieves something.
func _progress() -> String:
	var dive := session.resolver()
	return "%d|%d|%d|%d|%d|%d|%d|%d" % [session.screen, dive.depth, dive.o2, dive.turn_counter,
		session.run.state.dive_number, session.run.state.banked_points,
		session.run.state.hand.gadgets.size(), session.run.state.hand.pending_offer_count()]
