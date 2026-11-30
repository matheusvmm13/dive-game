class_name RewardDraft
extends RefCounted

## The between-dive Reward Draft (locked rules §4): three Reward Cards, scaled by
## the Research Points banked on the dive that just surfaced.
##   1-7   Common Gadget Card
##   8-15  Rare Gadget Card or Suit Stat Boost (+3 Max O2 / +1 Battery Slot)
##   16+   Permanent Action Card Upgrade (I to II) or Passive Suit Module
## A surfacing with 0 points uses the lowest band. The rules do not say what a
## maxed-out build is offered at 16+; it falls back to Rare Gadgets.

enum Band { COMMON, RARE, PERMANENT }

const OFFER_SIZE := 3
const COMMON_MAX := 7
const RARE_MAX := 15
const O2_BOOST := 3
const BATTERY_BOOST := 1


static func band_for(points: int) -> Band:
	if points <= COMMON_MAX:
		return Band.COMMON
	if points <= RARE_MAX:
		return Band.RARE
	return Band.PERMANENT


static func offer(points: int, run: RunState, deck: GadgetDeck) -> Array[RewardCard]:
	var candidates: Array[RewardCard] = []
	match band_for(points):
		Band.COMMON:
			candidates = _gadgets(Gadgets.COMMON)
		Band.RARE:
			candidates = _gadgets(Gadgets.RARE)
			candidates.append(RewardCard.suit_o2())
			candidates.append(RewardCard.suit_battery())
		Band.PERMANENT:
			for card_id in ConveyorState.DEFAULT_ORDER:
				if run.level_of(card_id) < RunState.LEVEL_II:
					candidates.append(RewardCard.upgrade(card_id))
			for module_id in SuitModules.ALL:
				if not run.has_module(module_id):
					candidates.append(RewardCard.module(module_id))
	var cards := deck.pick(candidates, OFFER_SIZE)
	if cards.size() < OFFER_SIZE:
		var seen := {}
		for card in cards:
			seen[card.key()] = true
		var fillers: Array[RewardCard] = []
		for card in _gadgets(Gadgets.RARE):
			if not seen.has(card.key()):
				fillers.append(card)
		cards.append_array(deck.pick(fillers, OFFER_SIZE - cards.size()))
	return cards


## Applies a chosen card to the run. A gadget becomes a keep-one offer so a full
## hand can swap. Returns false when the run already has the permanent card.
static func apply(card: RewardCard, run: RunState) -> bool:
	match card.kind:
		RewardCard.Kind.GADGET:
			run.hand.offer([card.id] as Array[String], 1)
		RewardCard.Kind.SUIT_O2:
			run.max_o2_bonus += O2_BOOST
		RewardCard.Kind.SUIT_BATTERY:
			run.battery_slot_bonus += BATTERY_BOOST
		RewardCard.Kind.UPGRADE:
			if run.level_of(card.id) >= RunState.LEVEL_II:
				return false
			run.card_levels[card.id] = RunState.LEVEL_II
		RewardCard.Kind.MODULE:
			if run.has_module(card.id):
				return false
			run.modules.append(card.id)
	return true


static func _gadgets(ids: Array[String]) -> Array[RewardCard]:
	var cards: Array[RewardCard] = []
	for gadget_id in ids:
		cards.append(RewardCard.gadget(gadget_id))
	return cards
