class_name RewardCard
extends RefCounted

## One option on a Salvage Press melt tray.

enum Kind { GADGET, SUIT_O2, SUIT_POWER_CELL, UPGRADE, MODULE }

var kind: Kind
## Gadget id, card id (upgrade) or module id; empty for suit boosts.
var id: String = ""


static func gadget(gadget_id: String) -> RewardCard:
	return _make(Kind.GADGET, gadget_id)


static func suit_o2() -> RewardCard:
	return _make(Kind.SUIT_O2, "")


static func suit_power_cell() -> RewardCard:
	return _make(Kind.SUIT_POWER_CELL, "")


static func upgrade(card_id: String) -> RewardCard:
	return _make(Kind.UPGRADE, card_id)


static func module(module_id: String) -> RewardCard:
	return _make(Kind.MODULE, module_id)


static func _make(card_kind: Kind, card_id: String) -> RewardCard:
	var card := RewardCard.new()
	card.kind = card_kind
	card.id = card_id
	return card


## Identity for de-duplicating an offer.
func key() -> String:
	return "%d:%s" % [kind, id]


func label() -> String:
	match kind:
		Kind.GADGET:
			return "Gadget: " + humanize(id)
		Kind.SUIT_O2:
			return "Suit: +3 Max O2"
		Kind.SUIT_POWER_CELL:
			return "Suit: +1 Power Cell Slot"
		Kind.UPGRADE:
			return "Upgrade: %s to II" % humanize(id)
		Kind.MODULE:
			return "Module: " + humanize(id)
	return ""


## "TowCable" -> "Tow Cable".
static func humanize(identifier: String) -> String:
	var words := ""
	for i in identifier.length():
		var ch := identifier[i]
		if i > 0 and ch == ch.to_upper() and ch != ch.to_lower():
			words += " "
		words += ch
	return words
