class_name StratumConfig
extends RefCounted

## A level: X dives (2-4) to reach a Target Archive Point Quota (locked rules §1).
## The rules leave both numbers open; these are the MVP values, set from a sweep of the
## demo bot (scripts/balance_sweep.gd) against a model of the chunk pool.
##
## Dive count follows the level index, not the seed: free levels cycle 3, 4, 2 dives
## (the friendly three-dive level first). The seed only picks the trench.
##
## Trench depth ramps with the same index: the first free level is 10 tiles, the second
## 14, then every later one the full 18 (the dive cycle repeats, the depth does not).
##
## Quota is `12 x dives - 4` (20 / 32 / 44): about 80% of what a careful player banks in
## that many dives. Each dive is worth 10-11 RP of quota, while the best first dive the
## model finds is 16 RP, so no level is won on dive 1. A shallow trench holds less loot,
## so the quota is also capped by DEPTH_QUOTA_CAP (only the ten-tile level reaches it:
## 27 instead of 32).

const MIN_DIVES := 2
const MAX_DIVES := 4
const QUOTA_PER_DIVE := 12
const QUOTA_OFFSET := -4
const DIVE_CYCLE: Array[int] = [3, 4, 2]
const DEPTH_RAMP: Array[int] = [10, 14, 18]
## A quota may not ask for more than 75% of the loot the trench of that depth holds on
## average (37 / 59 / 99 RP). Only the ten-tile level reaches it: its least-rich seed
## holds 27 RP, so 32 would be unwinnable on about 5% of seeds.
const DEPTH_QUOTA_CAP := {10: 27, 14: 44, 18: 74}
## The richest first dive the chunk-pool model finds (RP). Below the smallest quota.
const BEST_MODELED_DIVE := 16

var dives: int
var quota: int
## Trench tiles for a free level; scripted levels ignore it.
var depth: int
## 1-5 for a run stratum from StratumTable. 0 for a free level or a hand-built row.
var index: int = 0
var stratum_name: String = ""
var story_beat: String = ""
var signature_hazard: String = ""


func _init(dive_count: int = 3, target_quota: int = 32, trench_depth: int = ChunkAssembler.LENGTH) -> void:
	dives = dive_count
	quota = target_quota
	depth = trench_depth


static func quota_for_dives(dive_count: int) -> int:
	return QUOTA_PER_DIVE * clampi(dive_count, MIN_DIVES, MAX_DIVES) + QUOTA_OFFSET


## The formula quota, held to what a trench of `trench_depth` tiles can pay.
static func quota_for_level(dive_count: int, trench_depth: int) -> int:
	return mini(quota_for_dives(dive_count), DEPTH_QUOTA_CAP.get(trench_depth, 999))


func duplicate_row() -> StratumConfig:
	var copy := StratumConfig.new(dives, quota, depth)
	copy.index = index
	copy.stratum_name = stratum_name
	copy.story_beat = story_beat
	copy.signature_hazard = signature_hazard
	return copy


## The `index`-th free level of a session (0 is the first). The balance sweep still
## uses this until S6-01. A run uses StratumTable, not this formula.
static func for_level(index: int) -> StratumConfig:
	var dive_count := DIVE_CYCLE[posmod(index, DIVE_CYCLE.size())]
	var trench_depth := depth_for_level(index)
	return StratumConfig.new(dive_count, quota_for_level(dive_count, trench_depth), trench_depth)


## 10, 14, then 18 from the third free level on.
static func depth_for_level(index: int) -> int:
	return DEPTH_RAMP[clampi(index, 0, DEPTH_RAMP.size() - 1)]
