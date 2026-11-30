class_name TowCableCard
extends RefCounted

## Tow Cable. L1: pull X tiles up, 1 O2 per tile. L2: pull X+2, 1 O2 per 2 tiles.
## Ignores weight. A pull can never take the last oxygen.


static func is_level_two(dive: TurnResolver) -> bool:
	return dive.run.level_of(ConveyorState.ID_TOW) >= RunState.LEVEL_II


static func max_pull(dive: TurnResolver, strength: int) -> int:
	return strength + (2 if is_level_two(dive) else 0)


static func oxygen_cost(level: int, tiles_moved: int) -> int:
	if level >= RunState.LEVEL_II:
		return (tiles_moved + 1) / 2
	return tiles_moved


static func check(dive: TurnResolver, strength: int, pull: int) -> String:
	if pull < 0 or pull > max_pull(dive, strength):
		return "Tow Cable pulls at most %d" % max_pull(dive, strength)
	var plan := dive.plan_walk(Direction.UP, pull)
	var cost := oxygen_cost(dive.run.level_of(ConveyorState.ID_TOW), plan.moved())
	if cost >= dive.o2:
		return "Not enough oxygen to run the winch"
	return ""


static func play(dive: TurnResolver, strength: int, pull: int) -> void:
	var plan := dive.walk(Direction.UP, pull)
	dive.o2 -= oxygen_cost(dive.run.level_of(ConveyorState.ID_TOW), plan.moved())
