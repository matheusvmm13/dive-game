class_name CardView
extends RefCounted

## What one cartridge on the belt shows and says. Built from the session; the scene only
## copies the fields. The name, the effect and the numbers go to the tooltip, never onto
## the sprite (ART_BIBLE 7.1).

var card_id: String = ""
var slot: int = 0
## The strength X of the card: its slot number plus the Power Cells spent on it. This is the
## number on the plate (REQ-UI-005).
var strength: int = 0
## What the card can do at that strength. It equals `strength` except for Propellers I, which
## loses the carried weight (REQ-CARD-001); `penalty` is that loss.
var power: int = 0
var penalty: int = 0
var level: int = 1
var selected: bool = false
var permitted: bool = true
var spent_cells: int = 0
var icon: Texture2D = null
var title: String = ""
var body: String = ""


static func for_slot(session: GameSession, slot_number: int) -> CardView:
	var planner := session.planner
	var slots := planner.display_slots()
	var view := CardView.new()
	if slot_number < 1 or slot_number > slots.size():
		return view
	view.card_id = slots[slot_number - 1]
	view.slot = slot_number
	view.selected = planner.slot == slot_number and not planner.flushing
	view.spent_cells = planner.power_cells if view.selected else 0
	view.strength = slot_number + view.spent_cells
	view.power = view.strength
	if view.card_id == ConveyorState.ID_PROPELLERS:
		view.penalty = view.strength - PropellersCard.budget(session.resolver(), view.strength)
		view.power -= view.penalty
	view.level = session.run.state.level_of(view.card_id)
	view.permitted = session.tutorial.permits_slot(slot_number)
	view.icon = icon_for(view.card_id)
	var tip := DisplayNames.tip(&"card", view.card_id)
	view.title = String(tip.get("title", DisplayNames.card(view.card_id)))
	if view.level >= RunState.LEVEL_II:
		view.title = DisplayNames.card_upgrade(view.card_id)
	view.body = view.tooltip_body(String(tip.get("body", "")))
	return view


static func icon_for(id: String) -> Texture2D:
	var path := "res://assets/sprites/cards/card_%s_48.png" % id
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


func tooltip_body(effect: String) -> String:
	var lines: PackedStringArray = [effect]
	var numbers := "Slot %d. Power %d." % [slot, strength]
	if spent_cells > 0:
		numbers += " %d Power Cell%s spent." % [spent_cells, "" if spent_cells == 1 else "s"]
	if penalty > 0:
		numbers += " Carried weight takes %d, so it moves at most %d." % [penalty, power]
	lines.append(numbers)
	if level >= RunState.LEVEL_II and DisplayNames.card_level_two(card_id) != "":
		lines.append(DisplayNames.card_level_two(card_id))
	return "\n".join(lines)
