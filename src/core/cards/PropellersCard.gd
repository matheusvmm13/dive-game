class_name PropellersCard
extends RefCounted

## Propellers. L1: move up to X minus carried weight (never below 1). L2: move up to
## X, ignoring weight. Moving zero tiles is legal.


static func budget(dive: TurnResolver, strength: int) -> int:
	if strength <= 0:
		return 0
	if dive.run.level_of(ConveyorState.ID_PROPELLERS) >= RunState.LEVEL_II:
		return strength
	return maxi(1, strength - dive.propellers_weight())


static func check(dive: TurnResolver, strength: int, direction: int, spaces: int) -> String:
	if direction != Direction.DOWN and direction != Direction.UP:
		return "Propellers need a direction"
	if spaces < 0:
		return "Cannot move a negative distance"
	if spaces > budget(dive, strength):
		return "Propellers can move at most %d" % budget(dive, strength)
	return ""


static func play(dive: TurnResolver, strength: int, direction: int, spaces: int) -> void:
	dive.walk(direction, spaces)
