class_name RunEndModel
extends RefCounted

## What the Run End screen will read in M3. In M2 the climate sequence is only
## this flag: a Vault win, and every 5-dot relic type already in the Codex.

var won: bool = false
var climate_sequence: bool = false
var picks_unspent: int = 0
var seed_text: String = ""
var headline: String = ""


static func from_profile(profile: ProfileData, vault_won: bool) -> RunEndModel:
	var model := RunEndModel.new()
	model.won = vault_won
	model.picks_unspent = profile.archive_picks_unspent
	model.climate_sequence = vault_won and ArchivePicks.climate_ready(profile)
	return model
