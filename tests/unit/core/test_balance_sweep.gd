extends GutTest

## The balance sweep (scripts/balance_sweep.gd) plays a stratum with the reference bot and
## prints one parsable line. REQ-BELT-010: it also runs with a 4-slot belt.

const Sweep := preload("res://scripts/balance_sweep.gd")
const SEEDS := 3


func after_each() -> void:
	ConveyorState.belt_size = ConveyorState.BELT_SIZE


func test_req_belt_010_sweep_reports_both_belt_sizes():
	var five := Sweep.report_lines(Sweep.run(SEEDS, 1, {"belt_size": 5}), 1, {"belt_size": 5})
	var four := Sweep.report_lines(Sweep.run(SEEDS, 1, {"belt_size": 4}), 1, {"belt_size": 4})
	assert_true(five[0].begins_with("stratum 1: depth 10, 3 dives, quota"), five[0])
	assert_true(four[0].begins_with("stratum 1: depth 10, 3 dives, quota"), four[0])
	assert_string_contains(five[1], "belt 5 slots")
	assert_string_contains(four[1], "belt 4 slots")
	assert_eq(ConveyorState.belt_size, ConveyorState.BELT_SIZE, "the experiment leaves the belt at its shipped size")


func test_req_belt_010_the_four_slot_sweep_plays_a_four_card_belt_without_sonar():
	ConveyorState.belt_size = 4
	var session := GameSession.new(1)
	session.start_stratum(1, 1)
	var slots := session.resolver().conveyor.slots
	assert_eq(slots.size(), 4)
	assert_false(slots.has(ConveyorState.ID_SONAR))
	assert_eq(slots[3], ConveyorState.ID_PROPELLERS)
	ConveyorState.belt_size = ConveyorState.BELT_SIZE
	var full := GameSession.new(1)
	full.start_stratum(1, 1)
	assert_eq(full.resolver().conveyor.slots.size(), ConveyorState.BELT_SIZE)


func test_the_report_line_holds_what_the_gate_parses():
	var line: String = Sweep.report_lines(Sweep.run(SEEDS, 2, {}), 2, {})[0]
	var parsed := RegEx.create_from_string("^stratum 2: depth 14, 3 dives, quota (\\d+): win rate (\\d+)%, haul mean [\\d.]+ p10 \\d+ p50 \\d+ p90 \\d+, best first dive (\\d+)$")
	assert_not_null(parsed.search(line), line)
	assert_gte(Sweep.win_rate_of(line), 0)


func test_the_sweep_plays_each_stratum_with_its_own_file_values():
	for stratum in range(1, 6):
		var row: Dictionary = Sweep.play(0, stratum, {})
		var def := Strata.at(stratum)
		assert_eq([row.depth, row.dives, row.quota], [def.depth, def.dives, def.quota], "stratum %d" % stratum)


func test_a_quota_override_changes_only_the_quota():
	var row: Dictionary = Sweep.play(0, 1, {"quota": 99})
	assert_eq(row.quota, 99)
	assert_eq(row.dives, Strata.at(1).dives)
	assert_false(row.won)

