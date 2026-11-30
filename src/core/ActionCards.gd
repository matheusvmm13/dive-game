class_name ActionCards
extends RefCounted

## Stateless card math. Effective strength S is SlotIndex + batteries spent.


static func propellers_move_spaces(strength: int, weight: int) -> int:
	return maxi(0, strength - weight)


## Load-Rated: carried weight never slows the winch.
static func tow_cable_ascend_spaces(strength: int) -> int:
	return ceili(strength / 2.0)
