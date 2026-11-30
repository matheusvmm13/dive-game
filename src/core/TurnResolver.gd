class_name TurnResolver
extends RefCounted

## Dive state and turn rules (oxygen, movement). Node-free so GUT can run it
## headless; the UI only calls into it.

## Sonar scanned these Mystery Tiles.
signal tiles_revealed(tiles: Array[TrenchTile])
## Sonar earned gadgets: draw `draw_count`, keep `keep_count`. The gadget deck
## (Wave D) listens; nothing here knows what a gadget is.
signal gadgets_drawn(draw_count: int, keep_count: int)

const MAX_O2 := 25
const VENT_O2_GAIN := 2
const VENT_TEMP_WEIGHT := 1
const GADGET_CACHE_DRAW := 1
const GADGET_CACHE_KEEP := 1

const IMMUNE_NONE := 0
const IMMUNE_ALL := 1
const IMMUNE_DOWN := 2

const OUTCOME_OK := "ok"
const OUTCOME_BLACKOUT := "blackout"
const OUTCOME_EXTRACTED := "extracted"

var depth: int = 0
var o2: int = MAX_O2
var carried: Array[Treasure] = []
var scrubber_reduction: int = 0
var extracted: bool = false
var blacked_out: bool = false

var run := RunState.new()
var conveyor := ConveyorState.new()
var trench := TrenchGraph.new()
var lane_choices: Array[int] = []

## Extra weight from a vent, applied for exactly one turn.
var temp_weight: int = 0
var next_turn_temp_weight: int = 0

var gadget_used_this_turn: bool = false
var turn_counter: int = 0

## Current Cut / Power Winch immunity, consumed by the next resolve_environment().
var _current_immunity: int = IMMUNE_NONE

## Salvage Magnet frees the first grab of each dive (see Treasure.weightless).
var _magnet_spent: bool = false


## An independent copy of the whole dive, used to preview a turn. Signals are
## not copied, so nothing listening to this resolver hears about the copy.
func clone() -> TurnResolver:
	var copy := TurnResolver.new()
	copy.depth = depth
	copy.o2 = o2
	copy.scrubber_reduction = scrubber_reduction
	copy.extracted = extracted
	copy.blacked_out = blacked_out
	copy.run = run.clone()
	copy.conveyor = conveyor.clone()
	copy.trench = trench.clone()
	copy.lane_choices = lane_choices.duplicate()
	copy.temp_weight = temp_weight
	copy.next_turn_temp_weight = next_turn_temp_weight
	copy.gadget_used_this_turn = gadget_used_this_turn
	copy.turn_counter = turn_counter
	copy._current_immunity = _current_immunity
	copy._magnet_spent = _magnet_spent
	for treasure in carried:
		copy.carried.append(treasure.clone())
	return copy


func set_trench(graph: TrenchGraph) -> void:
	trench = graph
	_reset_lane_choices()


## Lanes can only change while the player is above the fork's first row, so the
## route (and therefore depth) above the player never shifts under them.
func choose_lane(fork_index: int, lane: int) -> bool:
	if fork_index < 0 or fork_index >= lane_choices.size():
		return false
	if lane != ForkBlock.LEFT and lane != ForkBlock.RIGHT:
		return false
	if depth >= trench.fork_entry_depth(fork_index, lane_choices):
		return false
	lane_choices[fork_index] = lane
	return true


func start_dive() -> void:
	_reset_dive_effects()
	depth = 0
	o2 = max_o2()
	carried = []
	gadget_used_this_turn = false
	turn_counter = 0
	scrubber_reduction = 0
	extracted = false
	blacked_out = false
	temp_weight = 0
	next_turn_temp_weight = 0
	_current_immunity = IMMUNE_NONE
	_magnet_spent = false
	conveyor.reset_to_dive_default()
	if run.has_gear(PassiveGear.CAPACITOR_HARNESS):
		conveyor.batteries = maxi(conveyor.batteries, PassiveGear.CAPACITOR_START_BATTERIES)
	trench.reactivate_vents()
	_reset_lane_choices()


func set_carried(items: Array[Treasure]) -> void:
	carried = items.duplicate()


func max_o2() -> int:
	return PassiveGear.AUX_O2_TANK_MAX_O2 if run.has_gear(PassiveGear.AUX_O2_TANK) else MAX_O2


func total_weight() -> int:
	var weight := 0
	for t in carried:
		weight += t.effective_weight()
	return weight + temp_weight


func trench_end() -> int:
	return trench.length(lane_choices)


func play_propellers(slot_index: int, batteries_spent: int, direction: int, spaces: int) -> bool:
	return PropellersCard.play(self, slot_index, batteries_spent, direction, spaces)


func play_tow_cable(slot_index: int, batteries_spent: int, spaces: int, quick_hook: int = ActionCards.QUICK_HOOK_NONE) -> bool:
	return TowCableCard.play(self, slot_index, batteries_spent, spaces, quick_hook)


## Phase 1 gadget play: at most one per turn, from the hand, burned on use.
func use_gadget(gadget_id: String, target: GadgetTarget = GadgetTarget.new()) -> bool:
	if extracted or blacked_out or gadget_used_this_turn or not run.hand.has(gadget_id):
		return false
	if not Gadgets.use(self, gadget_id, target):
		return false
	run.hand.remove(gadget_id)
	gadget_used_this_turn = true
	return true


## Runs one whole turn (Phases 0-5). The action is first proven on a clone, so
## a refused turn leaves this dive exactly as it was, gadget included.
func execute_turn(action: TurnAction) -> TurnReport:
	var preview := simulate_action(action)
	if not preview.legal:
		preview.after = self
		return preview
	return TurnMachine.run(self, action)


## Previews a turn without touching this dive: the same machine, run on a clone.
func simulate_action(action: TurnAction) -> TurnReport:
	var scratch := clone()
	return TurnMachine.run(scratch, action)


## Phase 5.
func end_turn() -> void:
	gadget_used_this_turn = false
	turn_counter += 1


func play_rebreather(slot_index: int, batteries_spent: int) -> bool:
	return RebreatherCard.play(self, slot_index, batteries_spent)


func play_sonar(slot_index: int, batteries_spent: int, targets: Array[TrenchTile] = [], nudge_slot: int = 0) -> bool:
	return SonarCard.play(self, slot_index, batteries_spent, targets, nudge_slot)


func play_salvage(slot_index: int, batteries_spent: int, grab: bool, drop: Array[Treasure] = [], from_tile: TrenchTile = null, second_from: TrenchTile = null) -> bool:
	return SalvageCard.play(self, slot_index, batteries_spent, grab, drop, from_tile, second_from)


## Phase 3. Applies the terrain feature of the tile the action ended on (a
## Gadget Cache is collected, a vent or current takes effect). The
## current push is free (ignores weight) and never chains into another current.
## Vent weight set this turn becomes TempWeight for the next one.
func resolve_environment() -> void:
	if extracted:
		return
	var tile := current_tile()
	if tile != null:
		if tile.has_gadget_cache:
			tile.has_gadget_cache = false
			gadgets_drawn.emit(GADGET_CACHE_DRAW, GADGET_CACHE_KEEP)
		elif tile.has_vent and not tile.vent_dormant:
			o2 = mini(max_o2(), o2 + VENT_O2_GAIN)
			next_turn_temp_weight = VENT_TEMP_WEIGHT
			tile.vent_dormant = true
		elif tile.has_current() and not _current_is_blocked(tile):
			move(tile.current_dir, tile.current_strength)
	temp_weight = next_turn_temp_weight
	next_turn_temp_weight = 0
	_current_immunity = IMMUNE_NONE


func turn_o2_drain() -> int:
	var penalty_sum := 0
	for t in carried:
		penalty_sum += _o2_penalty_of(t)
	return 1 + penalty_sum


## What Phase 4 will take this turn: base drain minus the Scrubber, at least 1.
func pending_drain() -> int:
	return maxi(1, turn_o2_drain() - scrubber_reduction)


func apply_oxygen_drain() -> String:
	if extracted:
		return OUTCOME_EXTRACTED
	var drain := pending_drain()
	scrubber_reduction = 0
	for treasure in carried:
		treasure.drain_exempt_this_turn = false
	o2 -= drain
	if o2 <= 0:
		o2 = 0
		blacked_out = true
		return OUTCOME_BLACKOUT
	return OUTCOME_OK


func resolve_arrival_at_sub() -> String:
	# Phase 2/3 extract check jumps to DIVE_EXTRACT before Phase 4 drain.
	depth = 0
	extracted = true
	return OUTCOME_EXTRACTED


## --- Services for card plays (src/core/cards/) ---


func current_tile() -> TrenchTile:
	return trench.tile_at(depth, lane_choices)


func adjacent_tiles() -> Array[TrenchTile]:
	return trench.adjacent_tiles(depth, lane_choices)


## Effective strength for a play, or -1 when the slot does not hold that card
## or the battery spend is not allowed.
func card_strength(card_id: String, slot_index: int, batteries_spent: int) -> int:
	var playable := slot_index >= 1 and slot_index <= conveyor.slots.size() \
		and conveyor.slots[slot_index - 1] == card_id \
		and conveyor.can_spend_batteries(batteries_spent)
	return conveyor.effective_strength(slot_index, batteries_spent) if playable else -1


func commit_card(slot_index: int, batteries_spent: int) -> void:
	conveyor.try_spend_batteries(batteries_spent)
	conveyor.play_card(slot_index)


## Carried weight as Propellers feels it (Titanium Fins shave one, never below 0).
func propellers_weight() -> int:
	var fins := 1 if run.has_gear(PassiveGear.TITANIUM_FINS) else 0
	return maxi(0, total_weight() - fins)


func grant_current_immunity(mode: int) -> void:
	_current_immunity = mode


func carries_all(items: Array[Treasure]) -> bool:
	var remaining := carried.duplicate()
	for item in items:
		var index := remaining.find(item)
		if index == -1:
			return false
		remaining.remove_at(index)
	return true


func pick_up(tile: TrenchTile, treasure: Treasure) -> void:
	tile.take(treasure)
	carried.append(treasure)
	if run.has_gear(PassiveGear.SALVAGE_MAGNET) and not _magnet_spent:
		treasure.weightless = true
		_magnet_spent = true


## Moves along the route, stopping at the submarine or TrenchEnd. Reaching
## depth 0 extracts immediately, before any Phase 4 drain.
func move(direction: int, spaces: int) -> void:
	depth = clampi(depth + direction * spaces, 0, trench_end())
	if depth == 0:
		extracted = true


func _o2_penalty_of(treasure: Treasure) -> int:
	if treasure.drain_exempt_this_turn or treasure.o2_free:
		return 0
	if run.has_gear(PassiveGear.PRESSURE_EXOSUIT) and treasure.tier >= 3:
		return 1
	return treasure.o2_penalty


func _current_is_blocked(tile: TrenchTile) -> bool:
	return _current_immunity == IMMUNE_ALL \
		or (_current_immunity == IMMUNE_DOWN and tile.current_dir == Direction.DOWN)


## Undoes everything that lasts "for the rest of the dive".
func _reset_dive_effects() -> void:
	for treasure in carried:
		treasure.reset_dive_effects()
	for entry in trench.all_tiles(lane_choices):
		entry.tile.restore_current()
		for treasure in entry.tile.treasures:
			treasure.reset_dive_effects()


func _reset_lane_choices() -> void:
	lane_choices = []
	for _i in trench.fork_count():
		lane_choices.append(ForkBlock.LEFT)
