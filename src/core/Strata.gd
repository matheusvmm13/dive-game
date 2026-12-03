class_name Strata
extends RefCounted

## The five run strata, read from GameContent. A stratum seed is
## run_seed * 5 + stratum_number (1-5).


static func count() -> int:
	return 5


static func at(stratum_number: int) -> StratumConfig:
	var info := _info(stratum_number)
	var row := StratumConfig.new(info.dives, info.start_quota, info.depth)
	row.index = info.index
	row.stratum_name = info.display_name
	row.story_beat = info.story_beat
	row.signature_hazard = String(info.signature_hazard)
	return row


static func all() -> Array[StratumConfig]:
	var rows: Array[StratumConfig] = []
	for n in count():
		rows.append(at(n + 1))
	return rows


static func names() -> Array[String]:
	var out: Array[String] = []
	for row in all():
		out.append(row.stratum_name)
	return out


static func depths() -> Array[int]:
	var out: Array[int] = []
	for row in all():
		out.append(row.depth)
	return out


static func dives() -> Array[int]:
	var out: Array[int] = []
	for row in all():
		out.append(row.dives)
	return out


static func quotas() -> Array[int]:
	var out: Array[int] = []
	for row in all():
		out.append(row.quota)
	return out


static func stratum_seed(run_seed: int, stratum_number: int) -> int:
	return run_seed * 5 + stratum_number


static func trench_for(run_seed: int, stratum_number: int) -> TrenchGraph:
	var row := at(stratum_number)
	return TrenchGenerator.generate(stratum_seed(run_seed, stratum_number), row.depth, stratum_number)


static func _info(stratum_number: int) -> GameContent.StratumInfo:
	for id in RelicSource.content.strata:
		var info: GameContent.StratumInfo = RelicSource.content.stratum(id)
		if info.index == stratum_number:
			return info
	return null
