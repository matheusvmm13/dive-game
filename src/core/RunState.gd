class_name RunState
extends RefCounted

## Everything that survives between dives: Archive Points (the only progression
## metric), the level, upgrades, suit stats and the tool hand.

const BASE_MAX_O2 := 25
const O2_BOOST := 3
const LEVEL_I := 1
const LEVEL_II := 2

var archive_points: int = 0
## AP already banked in earlier strata of this run. The live stratum total is
## archive_points. total_ap() is the sum.
var run_ap: int = 0
var run_seed: int = 0
## 0 before the first stratum. 1-5 once begin_stratum has run.
var stratum_index: int = 0
var stratum_seed: int = 0
var level := StratumConfig.new()
var dive_number: int = 0
var dive_active: bool = false
## A Training lesson. Finds in that run do not enter the Codex or Archive Picks.
var training: bool = false
## Only upgraded cards are stored: card id -> level. Everything else is level I.
var card_levels: Dictionary = {}
var modules: Array[String] = []
var max_o2_bonus: int = 0
var power_cell_slot_bonus: int = 0
var hand := ToolHand.new()
var codex := Codex.new()
## Empty means every tool is offered (free levels and older tests). A profile
## passes ToolUnlocks.fresh() or the saved unlock list.
var unlocked_tools: Array[String] = []
## Run RNG for Loaded Dice and other seeded rolls (GDD designer's call 20).
var rng := RandomNumberGenerator.new()
## Belt for the next dive when it is not the full five cards (tutorial); empty for
## normal play. RunLoop clears it after the first dive.
var starting_belt: Array[String] = []


## Start stratum `stratum_number` (1-5). AP banked so far joins the run total.
## The new stratum counts from 0 toward its own quota.
func begin_stratum(stratum_number: int) -> void:
	run_ap += archive_points
	archive_points = 0
	stratum_index = stratum_number
	stratum_seed = StratumTable.stratum_seed(run_seed, stratum_number)
	level = StratumTable.at(stratum_number)
	dive_number = 0
	dive_active = false


func total_ap() -> int:
	return run_ap + archive_points


func max_o2() -> int:
	return BASE_MAX_O2 + max_o2_bonus


func max_power_cells() -> int:
	return ConveyorState.BASE_MAX_POWER_CELLS + power_cell_slot_bonus


func belt_order() -> Array[String]:
	return starting_belt if not starting_belt.is_empty() else ConveyorState.strings(ConveyorState.DEFAULT_ORDER)


func level_of(card_id: String) -> int:
	return card_levels.get(card_id, LEVEL_I)


func upgraded_card_count() -> int:
	return card_levels.size()


func has_module(module_id: String) -> bool:
	return modules.has(module_id)


func clone() -> RunState:
	var copy := RunState.new()
	copy.archive_points = archive_points
	copy.run_ap = run_ap
	copy.run_seed = run_seed
	copy.stratum_index = stratum_index
	copy.stratum_seed = stratum_seed
	copy.level = level.duplicate_row()
	copy.dive_number = dive_number
	copy.dive_active = dive_active
	copy.training = training
	copy.card_levels = card_levels.duplicate()
	copy.modules = modules.duplicate()
	copy.max_o2_bonus = max_o2_bonus
	copy.power_cell_slot_bonus = power_cell_slot_bonus
	copy.hand = hand.clone()
	copy.codex = codex.duplicate_state()
	copy.unlocked_tools = unlocked_tools.duplicate()
	copy.rng.seed = rng.seed
	copy.starting_belt = starting_belt.duplicate()
	return copy
