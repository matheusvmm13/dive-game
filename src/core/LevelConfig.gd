class_name LevelConfig
extends RefCounted

## A level: X dives (2-4) to reach a Target Research Point Quota (locked rules §1).
## The rules leave both numbers open; these are the MVP values, set from a sweep of the
## demo bot (scripts/balance_sweep.gd) against a model of the chunk pool.
##
## Dive count follows the level index, not the seed: free levels cycle 3, 4, 2 dives
## (the friendly three-dive level first). The seed only picks the trench.
##
## Quota is `12 x dives - 4` (20 / 32 / 44): about 80% of what a careful player banks
## in that many dives. Each dive is worth 10-11 RP of quota, while the best first dive
## the model finds is 16 RP, so no level is won on dive 1.

const MIN_DIVES := 2
const MAX_DIVES := 4
const QUOTA_PER_DIVE := 12
const QUOTA_OFFSET := -4
const DIVE_CYCLE: Array[int] = [3, 4, 2]
## The richest first dive the chunk-pool model finds (RP). Below the smallest quota.
const BEST_MODELED_DIVE := 16

var dives: int
var quota: int


func _init(dive_count: int = 3, target_quota: int = 32) -> void:
	dives = dive_count
	quota = target_quota


static func quota_for_dives(dive_count: int) -> int:
	return QUOTA_PER_DIVE * clampi(dive_count, MIN_DIVES, MAX_DIVES) + QUOTA_OFFSET


## The `index`-th free level of a session (0 is the first).
static func for_level(index: int) -> LevelConfig:
	var dive_count := DIVE_CYCLE[posmod(index, DIVE_CYCLE.size())]
	return LevelConfig.new(dive_count, quota_for_dives(dive_count))
