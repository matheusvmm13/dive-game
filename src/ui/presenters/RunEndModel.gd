class_name RunEndModel
extends RefCounted

## What the Run End screen will read in M3. In M2 the climate sequence is only
## this flag: a Vault win, and every 5-dot relic type already in the Codex.

var won: bool = false
var climate_sequence: bool = false
var picks_unspent: int = 0
var seed_text: String = ""
var headline: String = ""
var stratum_line: String = ""
var points_line: String = ""
var picks_line: String = ""
var warning: String = ""


static func from_profile(profile: ProfileData, vault_won: bool) -> RunEndModel:
	var model := RunEndModel.new()
	model.won = vault_won
	model.picks_unspent = profile.archive_picks_unspent
	model.climate_sequence = vault_won and ArchivePicks.climate_ready(profile)
	return model


## Adds the stratum reached and the run's points from the session the screen is bound to.
static func fill(model: RunEndModel, session: GameSession) -> void:
	if model == null or session == null:
		return
	var state := session.run.state
	if state.stratum_index >= 1 and state.stratum_index <= Strata.count():
		model.stratum_line = "Reached %s" % Strata.at(state.stratum_index).stratum_name
	model.points_line = "%d Archive Points" % state.run_ap
