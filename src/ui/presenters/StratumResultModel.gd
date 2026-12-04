class_name StratumResultModel
extends RefCounted

## Quota met, blackout, or quota failed, plus the next stratum. The stats are label pairs for the
## `Stats` grid; the next stratum fields are empty when the run ends here.

enum Kind { EMPTY, WON, LOST, DIVE_OVER }

var kind: Kind = Kind.EMPTY
var headline: String = ""
var points_line: String = ""
var next_name: String = ""
var next_depth: String = ""
var next_dives: String = ""
var next_quota: String = ""
var action_text: String = "Continue"
var warning: String = ""
var ledger: LedgerModel = null
var stats: Array[PackedStringArray] = []


## The whole result of the stratum for `session`: the host's headline and action, the ledger,
## the stats and the next stratum. An empty model without a session.
static func from(session: GameSession) -> StratumResultModel:
	var model := StratumResultModel.new()
	if session == null:
		return model
	var hud := HudModel.from(session)
	var state := session.run.state
	if session.run.phase == RunLoop.Phase.LOST:
		model.kind = Kind.LOST
		model.headline = "Stratum lost"
		model.action_text = "Run End"
	elif session.won():
		model.kind = Kind.WON
		model.headline = "Quota met"
		model.action_text = "Run End" if session.run.run_over else "Next stratum"
	else:
		model.kind = Kind.DIVE_OVER
		model.headline = "Dive over"
		model.action_text = "Continue"
	model.points_line = hud.score_label()
	model.ledger = LedgerModel.for_level(session)
	model.stats.append(PackedStringArray(["Archive Points", "%d of %d" % [state.archive_points, state.level.quota]]))
	model.stats.append(PackedStringArray(["Dives used", "%d of %d" % [mini(state.dive_number, state.level.dives), state.level.dives]]))
	var upcoming := state.stratum_index + 1
	if model.kind == Kind.WON and not session.run.run_over and upcoming <= Strata.count():
		var next := Strata.at(upcoming)
		model.next_name = next.stratum_name
		model.next_depth = "Depth %d" % next.depth
		model.next_dives = "%d dives" % next.dives
		model.next_quota = "Quota %d" % next.quota
	else:
		model.next_name = hud.stratum_name
	return model
