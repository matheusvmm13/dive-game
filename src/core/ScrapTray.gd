class_name ScrapTray
extends RefCounted

## What Scrapping a relic at the Sorting Bench offers (GDD section 5.8).
##   1-2 dots  up to 3 distinct unlocked Common tools (affinity first)
##   3-5 dots  up to 3 options: tool (affinity/Rare/Common fallback), +3 Max O2,
##             +1 Power Cell Slot, Level II upgrade. No Suit Modules.
## Unlocked tools are passed in (M1 has no unlock system yet; callers pass all 12).

const TRAY_SIZE := 3
const BETTER_FROM_DOTS := 3
const O2_BOOST := 3
const POWER_CELL_BOOST := 1


static func is_better(dots: int) -> bool:
	return dots >= BETTER_FROM_DOTS


## Only a Level II upgrade is unique across one bench (REQ-BENCH-006).
static func is_unique(card: RewardCard) -> bool:
	return card.kind == RewardCard.Kind.UPGRADE


static func offer(
	relic: Treasure,
	run: RunState,
	deck: ToolDeck,
	unlocked: Array,
	taken: Array[RewardCard] = []
) -> Array[RewardCard]:
	if not is_better(relic.dots):
		return _low_tray(relic, deck, unlocked)
	return _high_tray(relic, run, deck, unlocked, taken)


## Applies a chosen option to the run. A tool becomes a keep-one offer so a full
## hand can swap. Returns false when the run already has the lasting option.
static func apply(card: RewardCard, run: RunState) -> bool:
	match card.kind:
		RewardCard.Kind.GADGET:
			run.hand.offer([card.id] as Array[String], 1)
		RewardCard.Kind.SUIT_O2:
			run.max_o2_bonus += O2_BOOST
		RewardCard.Kind.SUIT_POWER_CELL:
			run.power_cell_slot_bonus += POWER_CELL_BOOST
		RewardCard.Kind.UPGRADE:
			if run.level_of(card.id) >= RunState.LEVEL_II:
				return false
			run.card_levels[card.id] = RunState.LEVEL_II
		_:
			return false
	return true


static func _low_tray(relic: Treasure, deck: ToolDeck, unlocked: Array) -> Array[RewardCard]:
	var commons: Array[String] = []
	for tool_id in Tools.COMMON:
		var name := String(tool_id)
		if unlocked.has(name):
			commons.append(name)
	if commons.is_empty():
		return [] as Array[RewardCard]
	var ordered: Array[String] = []
	if unlocked.has(relic.affinity) and Tools.COMMON.has(StringName(relic.affinity)):
		ordered.append(relic.affinity)
	var rest: Array[String] = []
	for tool_id in commons:
		if tool_id != relic.affinity:
			rest.append(tool_id)
	while ordered.size() < TRAY_SIZE and not rest.is_empty():
		ordered.append(rest.pop_at(deck.rng().randi_range(0, rest.size() - 1)))
	return _tools(ordered)


static func _high_tray(
	relic: Treasure,
	run: RunState,
	deck: ToolDeck,
	unlocked: Array,
	taken: Array[RewardCard]
) -> Array[RewardCard]:
	var cards: Array[RewardCard] = []
	var tool_opt := _tool_option(relic, unlocked, deck)
	if tool_opt != null:
		cards.append(tool_opt)
	var lasting := _lasting(run, taken)
	cards.append_array(deck.pick(lasting, TRAY_SIZE - cards.size()))
	return cards


## Affinity if unlocked, else random unlocked Rare, else random unlocked Common, else none.
static func _tool_option(relic: Treasure, unlocked: Array, deck: ToolDeck) -> RewardCard:
	if unlocked.has(relic.affinity) and Tools.ALL.has(StringName(relic.affinity)):
		return RewardCard.tool(relic.affinity)
	var rares: Array[String] = []
	for tool_id in Tools.RARE:
		var rare_name := String(tool_id)
		if unlocked.has(rare_name):
			rares.append(rare_name)
	if not rares.is_empty():
		return RewardCard.tool(rares[deck.rng().randi_range(0, rares.size() - 1)])
	var commons: Array[String] = []
	for tool_id in Tools.COMMON:
		var common_name := String(tool_id)
		if unlocked.has(common_name):
			commons.append(common_name)
	if not commons.is_empty():
		return RewardCard.tool(commons[deck.rng().randi_range(0, commons.size() - 1)])
	return null


static func _lasting(run: RunState, taken: Array[RewardCard]) -> Array[RewardCard]:
	var held := {}
	for card in taken:
		held[card.key()] = true
	var found: Array[RewardCard] = [RewardCard.suit_o2(), RewardCard.suit_power_cell()]
	for card_id in ConveyorState.DEFAULT_ORDER:
		var name := String(card_id)
		if run.level_of(name) < RunState.LEVEL_II:
			found.append(RewardCard.upgrade(name))
	return found.filter(func(card: RewardCard) -> bool: return not held.has(card.key()))


static func _tools(ids: Array[String]) -> Array[RewardCard]:
	var cards: Array[RewardCard] = []
	for tool_id in ids:
		cards.append(RewardCard.tool(tool_id))
	return cards
