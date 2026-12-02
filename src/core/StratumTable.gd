class_name StratumTable
extends RefCounted

## The five strata of a run (GDD section 5.9). Start quotas are data. The balance
## sweep replaces them at M6. M3 moves this table to StratumDef files.
##
## A stratum seed is `run_seed * 5 + stratum_number` (stratum_number is 1-5).
## The same run seed always builds the same five trenches.

const NAMES: Array[String] = ["Shallows", "Streets", "Tunnels", "Foundations", "Vault"]
const DEPTHS: Array[int] = [10, 14, 18, 18, 18]
const DIVES: Array[int] = [3, 3, 3, 4, 4]
const QUOTAS: Array[int] = [27, 32, 32, 44, 44]
const STORIES: Array[String] = [
	"People painted arrows on the roofs. The arrows point inland.",
	"Sandbags sit at every door. The water came in anyway.",
	"A train waits with its doors open. Nobody is inside.",
	"The pumps ran until the end. Their switches are still on.",
	"Someone sealed the records in. Someone meant them to be found.",
]
## Empty for the Shallows (no new tile). "all" for the Vault.
const HAZARDS: Array[String] = ["", "silt_cloud", "cable_snag", "toxic_pocket", "all"]


static func count() -> int:
	return NAMES.size()


static func at(stratum_number: int) -> StratumConfig:
	var i := stratum_number - 1
	var row := StratumConfig.new(DIVES[i], QUOTAS[i], DEPTHS[i])
	row.index = stratum_number
	row.stratum_name = NAMES[i]
	row.story_beat = STORIES[i]
	row.signature_hazard = HAZARDS[i]
	return row


static func all() -> Array[StratumConfig]:
	var rows: Array[StratumConfig] = []
	for n in count():
		rows.append(at(n + 1))
	return rows


static func stratum_seed(run_seed: int, stratum_number: int) -> int:
	return run_seed * 5 + stratum_number


static func trench_for(run_seed: int, stratum_number: int) -> TrenchGraph:
	var row := at(stratum_number)
	return TrenchGenerator.generate(stratum_seed(run_seed, stratum_number), row.depth, stratum_number)
