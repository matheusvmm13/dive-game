class_name PropellersCard
extends RefCounted

## Propellers play: move up or down. Validated in full before any state changes.


static func play(dive: TurnResolver, slot_index: int, batteries_spent: int, direction: int, spaces: int) -> bool:
	if direction != Direction.DOWN and direction != Direction.UP:
		return false
	var strength := dive.card_strength(ConveyorState.ID_PROPELLERS, slot_index, batteries_spent)
	if strength < 0:
		return false
	var level := dive.run.level_of(ConveyorState.ID_PROPELLERS)
	if spaces < 0 or spaces > ActionCards.propellers_move_spaces(strength, dive.propellers_weight(), level):
		return false
	dive.commit_card(slot_index, batteries_spent)
	if ActionCards.propellers_cuts_currents(strength, level):
		dive.grant_current_immunity(TurnResolver.IMMUNE_ALL)
	dive.move(direction, spaces)
	return true
