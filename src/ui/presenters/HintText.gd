class_name HintText
extends RefCounted

## The one-line prompt shown at the bottom of the trench.


static func for_session(session: GameSession) -> String:
	var planner := session.planner
	if planner.gadget_id != "" and not planner.gadget_ready():
		return DisplayNames.gadget_hint(planner.gadget_id)
	if not planner.has_selection():
		return ""
	if planner.is_targeted():
		return "Tap again or CONFIRM to go" if planner.focus != null else "Tap a highlighted tile"
	var preview := planner.preview()
	if preview == null:
		return ""
	if not preview.legal:
		return DisplayNames.reason(preview.reason)
	return "Tap the card again or CONFIRM"
