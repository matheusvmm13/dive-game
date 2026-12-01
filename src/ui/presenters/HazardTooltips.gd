class_name HazardTooltips
extends RefCounted

## Contextual tooltips for the hazards lesson (teaching level 4). They are not
## prompts: they appear while the situation holds (Propellers selected with Brittle
## Coral in reach; a move that lands on an Ocean Current is previewed or hovered)
## and need no tap. Scene-free: the painter just draws what this returns.

enum Kind { CORAL, CURRENT }

const CORAL_TEXT := "Brittle Coral: Costs +1 Movement to smash through, clearing the path permanently."
const CURRENT_TEXT := "Ocean Current: Pushes you 1-2 tiles in the arrow's direction at turn end."


class Tooltip:
	var kind: int
	var text: String
	## Row the hazard is drawn on, to point at.
	var row: int


## The tooltip for the planner's current state, or null. `hover` is the destination
## under the pointer, if any.
static func for_session(session: GameSession, hover: TurnPlanner.Destination = null) -> Tooltip:
	if not session.tutorial.tooltips_enabled():
		return null
	var planner := session.planner
	if not planner.has_selection() or not planner.is_targeted():
		return null
	return for_destinations(session, planner.destinations(), hover)


## Same as `for_session`, reusing already-computed destinations (avoids re-running
## `TurnMachine.simulate()` on every frame).
static func for_destinations(session: GameSession, destinations: Array[TurnPlanner.Destination], hover: TurnPlanner.Destination = null) -> Tooltip:
	if not session.tutorial.tooltips_enabled():
		return null
	var planner := session.planner
	if not planner.has_selection() or not planner.is_targeted():
		return null
	if hover != null and hover.tile != null and hover.tile.has_current():
		return _make(Kind.CURRENT, hover.row)
	if planner.selected_card_id() == ConveyorState.ID_PROPELLERS:
		var coral_depth := _first_coral(destinations)
		if coral_depth > 0:
			return _make(Kind.CORAL, planner.dive.trench.row_of(coral_depth))
	for destination in destinations:
		if destination.tile != null and destination.tile.has_current():
			return _make(Kind.CURRENT, destination.row)
	return null


static func _first_coral(destinations: Array[TurnPlanner.Destination]) -> int:
	var row := 0
	for destination in destinations:
		for depth in destination.smashed:
			if row == 0 or depth < row:
				row = depth
	return row


static func _make(kind: int, row: int) -> Tooltip:
	var tip := Tooltip.new()
	tip.kind = kind
	tip.row = row
	tip.text = CORAL_TEXT if kind == Kind.CORAL else CURRENT_TEXT
	return tip
