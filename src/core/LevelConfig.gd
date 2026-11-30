class_name LevelConfig
extends RefCounted

## A level: X dives (2-4) to reach a Target Research Point Quota (locked rules §1).
## The quota per dive count is a tunable placeholder the rules leave open.

const MIN_DIVES := 2
const MAX_DIVES := 4
const QUOTA_PER_DIVE := 8
const QUOTA_BASE := 6

var dives: int
var quota: int


func _init(dive_count: int = 3, target_quota: int = 30) -> void:
	dives = dive_count
	quota = target_quota


static func quota_for_dives(dive_count: int) -> int:
	return QUOTA_BASE + QUOTA_PER_DIVE * dive_count


static func for_seed(seed_value: int) -> LevelConfig:
	var dive_count := MIN_DIVES + posmod(seed_value, MAX_DIVES - MIN_DIVES + 1)
	return LevelConfig.new(dive_count, quota_for_dives(dive_count))
