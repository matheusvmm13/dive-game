class_name MeltTray
extends RefCounted

## What melting a relic at the Salvage Press offers: three options, pick one.
##   1-2 dots  three different Common Gadgets
##   3-5 dots  three better options: Rare Gadgets, +3 Max O2, +1 Power Cell Slot, a
##             Level II flip for a card still at I, or a Suit Module. At least one
##             of the three is a lasting boost when any is left to offer.
## Lasting options already in the run, or already picked for another relic on the
## same bench, are not offered again.

const TRAY_SIZE := 3
const BETTER_FROM_DOTS := 3
const O2_BOOST := 3
const POWER_CELL_BOOST := 1


static func is_better(dots: int) -> bool:
	return dots >= BETTER_FROM_DOTS


## True for options that can only be taken once: a card flip or a Suit Module.
static func is_unique(card: RewardCard) -> bool:
	return card.kind == RewardCard.Kind.UPGRADE or card.kind == RewardCard.Kind.MODULE


static func offer(dots: int, run: RunState, deck: GadgetDeck, taken: Array[RewardCard] = []) -> Array[RewardCard]:
	if not is_better(dots):
		return deck.pick(_gadgets(Gadgets.COMMON), TRAY_SIZE)
	var lasting := _lasting(run, taken)
	var cards: Array[RewardCard] = []
	if not lasting.is_empty():
		cards = deck.pick(lasting, 1)
	var rest: Array[RewardCard] = _gadgets(Gadgets.RARE)
	for card in lasting:
		if card.key() != cards[0].key():
			rest.append(card)
	cards.append_array(deck.pick(rest, TRAY_SIZE - cards.size()))
	return cards


## Applies a chosen option to the run. A gadget becomes a keep-one offer so a full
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
		RewardCard.Kind.MODULE:
			if run.has_module(card.id):
				return false
			run.modules.append(card.id)
	return true


static func _lasting(run: RunState, taken: Array[RewardCard]) -> Array[RewardCard]:
	var held := {}
	for card in taken:
		held[card.key()] = true
	var found: Array[RewardCard] = [RewardCard.suit_o2(), RewardCard.suit_power_cell()]
	for card_id in ConveyorState.DEFAULT_ORDER:
		if run.level_of(card_id) < RunState.LEVEL_II:
			found.append(RewardCard.upgrade(card_id))
	for module_id in SuitModules.ALL:
		if not run.has_module(module_id):
			found.append(RewardCard.module(module_id))
	return found.filter(func(card: RewardCard) -> bool: return not held.has(card.key()))


static func _gadgets(ids: Array[String]) -> Array[RewardCard]:
	var cards: Array[RewardCard] = []
	for gadget_id in ids:
		cards.append(RewardCard.gadget(gadget_id))
	return cards
