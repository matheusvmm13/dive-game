class_name TurnaroundWarning
extends RefCounted

## The air warning, read straight from the rules: with a relic in the pack and half
## the oxygen gone it is time to head home (the same half-way mark the tutorial
## teaches); when the next turn's drain would take every last breath the dive blacks
## out unless the player surfaces or breathes this turn.

const NONE := 0
const LOW_AIR := 1
const BLACKOUT_RISK := 2

const TEXTS := {
	NONE: "",
	LOW_AIR: "LOW AIR - HEAD HOME",
	BLACKOUT_RISK: "BLACKOUT NEXT TURN",
}


static func level(dive: TurnResolver) -> int:
	if dive.is_over():
		return NONE
	if dive.o2 <= dive.next_turn_drain():
		return BLACKOUT_RISK
	if not dive.carried.is_empty() and dive.o2 <= dive.max_o2() / 2:
		return LOW_AIR
	return NONE


static func text(warning: int) -> String:
	return TEXTS[warning]


static func pulses_submarine(warning: int) -> bool:
	return warning != NONE
