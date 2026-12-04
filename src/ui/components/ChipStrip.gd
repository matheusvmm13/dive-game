class_name ChipStrip
extends HBoxContainer

## The preview of the selected card as a few short chips (`PreviewSummary`): what the turn
## would do before it is played, including the air gain, the drain and the O2 that results.
## Empty when no card is selected.

const VARIATIONS := {
	PreviewSummary.GOOD: &"ChipGood",
	PreviewSummary.WARN: &"ChipWarn",
	PreviewSummary.BAD: &"ChipBad",
	PreviewSummary.INFO: &"ChipInfo",
}

@onready var hint_label: Label = $HintLabel


func refresh(session: GameSession) -> void:
	if not is_node_ready():
		return
	var chips: Array[PreviewSummary.Chip] = []
	var hint := ""
	if session != null:
		var planner := session.planner
		var report := planner.preview()
		if report != null:
			chips = PreviewSummary.chips(session.resolver(), report, planner.previewed_action())
			if not report.legal:
				hint = report.detail
	for index in get_child_count():
		var node := get_child(index) as Label
		if node == hint_label:
			continue
		node.visible = index < chips.size()
		if node.visible:
			node.text = chips[index].text
			node.theme_type_variation = VARIATIONS.get(chips[index].tone, &"ChipInfo")
	hint_label.text = hint
	hint_label.visible = hint != ""
