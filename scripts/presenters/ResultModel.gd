class_name ResultModel
extends RefCounted

## The end-of-level screen: a win, a missed quota, or a blackout on the last dive,
## with the haul summary and the buttons that apply (retry only after a loss).

enum Kind { WON, QUOTA_FAILED, BLACKOUT }
enum Action { NEXT, RETRY }


class ResultButton:
	var label: String
	var action: int


var kind: int
var title: String
var subtitle: String
var good: bool
var progress: String
var share: float
var lines: Array[String] = []
var buttons: Array[ResultButton] = []


static func from(session: GameSession) -> ResultModel:
	var model := ResultModel.new()
	var state := session.run.state
	var won := session.won()
	var blackout := session.run.last_outcome == TurnResolver.OUTCOME_BLACKOUT
	model.good = won
	if won:
		model.kind = Kind.WON
		model.title = "QUOTA MET"
		model.subtitle = "THE LAB HAS WHAT IT NEEDS"
	elif blackout:
		model.kind = Kind.BLACKOUT
		model.title = "BLACKOUT"
		model.subtitle = "OUT OF DIVES: YOUR RELICS SIT IN THE RUIN STACK"
	else:
		model.kind = Kind.QUOTA_FAILED
		model.title = "QUOTA FAILED"
		model.subtitle = "OUT OF DIVES BELOW THE QUOTA"
	model.progress = "%d / %d" % [state.research_points, state.level.quota]
	model.share = clampf(float(state.research_points) / maxf(state.level.quota, 1.0), 0.0, 1.0)
	if model.kind == Kind.BLACKOUT:
		model.lines.append("%d PTS LOST IN THE RUIN STACK" % session.last_dive.points_lost)
	model.lines.append("%d OF %d DIVES USED" % [state.dive_number, state.level.dives])
	model.lines.append("%d PTS BANKED" % state.research_points)
	model.lines.append("%d RELIC%s MELTED" % [session.level_melted, "" if session.level_melted == 1 else "S"])
	model.buttons = _buttons(session, won)
	return model


static func _buttons(session: GameSession, won: bool) -> Array[ResultButton]:
	var found: Array[ResultButton] = []
	if not won and not session.is_tutorial:
		found.append(_button("RETRY LEVEL", Action.RETRY))
	found.append(_button(session.result_label(), Action.NEXT))
	return found


static func _button(label: String, action: int) -> ResultButton:
	var button := ResultButton.new()
	button.label = label
	button.action = action
	return button
