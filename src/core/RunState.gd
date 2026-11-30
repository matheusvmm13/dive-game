class_name RunState
extends RefCounted

## Everything that survives between dives within one run.

const DIVES_PER_RUN := 3
const LEVEL_I := 1
const LEVEL_II := 2

var banked_points: int = 0
var dive_number: int = 0
var dive_active: bool = false
## Only upgraded cards are stored: card id -> level. Everything else is level I.
var card_levels: Dictionary = {}
var gear: Array[String] = []
var hand := GadgetHand.new()


func level_of(card_id: String) -> int:
	return card_levels.get(card_id, LEVEL_I)


func upgraded_card_count() -> int:
	return card_levels.size()


func has_gear(gear_id: String) -> bool:
	return gear.has(gear_id)


func clone() -> RunState:
	var copy := RunState.new()
	copy.banked_points = banked_points
	copy.dive_number = dive_number
	copy.dive_active = dive_active
	copy.card_levels = card_levels.duplicate()
	copy.gear = gear.duplicate()
	copy.hand = hand.clone()
	return copy
