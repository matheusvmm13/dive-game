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


## Adds what the screen shows beyond the host's headline: the ledger, the stats and the next stratum.
## The screen calls it with the session it is bound to.
static func fill(model: StratumResultModel, session: GameSession) -> void:
	if model == null or session == null:
		return
	var state := session.run.state
	if session.run.phase == RunLoop.Phase.LOST:
		model.kind = Kind.LOST
	elif session.won():
		model.kind = Kind.WON
	else:
		model.kind = Kind.DIVE_OVER
	model.ledger = LedgerModel.for_level(session)
	model.stats.clear()
	model.stats.append(PackedStringArray(["Archive Points", "%d of %d" % [state.archive_points, state.level.quota]]))
	model.stats.append(PackedStringArray(["Dives used", "%d of %d" % [mini(state.dive_number, state.level.dives), state.level.dives]]))
	var upcoming := state.stratum_index + 1
	if model.kind == Kind.WON and not session.run.run_over and upcoming <= Strata.count():
		var next := Strata.at(upcoming)
		model.next_name = next.stratum_name
		model.next_depth = "Depth %d" % next.depth
		model.next_dives = "%d dives" % next.dives
		model.next_quota = "Quota %d" % next.quota
