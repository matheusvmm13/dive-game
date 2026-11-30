class_name ActionCards
extends RefCounted

## Stateless card math. Effective strength S is SlotIndex + batteries spent.


static func propellers_move_spaces(strength: int, weight: int) -> int:
	return maxi(0, strength - weight)


## Load-Rated: carried weight never slows the winch.
static func tow_cable_ascend_spaces(strength: int) -> int:
	return ceili(strength / 2.0)


## Highest dot tier Salvage can lift at strength S.
static func salvage_max_tier(strength: int) -> int:
	return mini(4, strength)
