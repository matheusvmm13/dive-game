extends GutTest

## A whole level driven through the real turn machine on a hand-built trench:
## surface with loot, bank it at the press, black out, recover the Ruin Stack, win.

const Factory := preload("res://tests/support/trench_factory.gd")

const PROPS := ConveyorState.ID_PROPELLERS
const TOW := ConveyorState.ID_TOW
const SALVAGE := ConveyorState.ID_SALVAGE


func _slot_of(loop: RunLoop, card_id: String) -> int:
	return loop.resolver.conveyor.slots.find(card_id) + 1


func _play(loop: RunLoop, action: TurnAction, label: String) -> TurnReport:
	var report := TurnMachine.execute(loop.resolver, action)
	assert_true(report.legal, "%s: %s %s" % [label, report.reason, report.detail])
	return report


func test_a_level_from_first_descent_to_quota():
	var loop := RunLoop.new(Factory.trench(".3.<.4"), StratumConfig.new(3, 18), 1)

	# Dive 1: take the 3-dot treasure at depth 2 and winch it home.
	assert_true(loop.begin_dive())
	assert_eq(loop.resolver.o2, 24, "turn one's drain")
	_play(loop, TurnAction.propellers(5, 0, Direction.DOWN, 2), "descend")
	_play(loop, TurnAction.salvage(_slot_of(loop, SALVAGE), 0, true), "pick up")
	assert_eq(loop.resolver.carried.size(), 1)
	_play(loop, TurnAction.tow_cable(_slot_of(loop, TOW), 0, 2), "winch")
	assert_true(loop.resolver.extracted)
	loop.end_dive()
	assert_eq(loop.phase, RunLoop.Phase.WORKBENCH)
	assert_eq(loop.state.archive_points, 0, "points wait for the press")
	assert_eq(loop.trench.length(), 2, "the emptied tile and the sand collapsed away")
	assert_true(BenchHelper.bank_all_loop(loop))
	assert_eq(loop.state.archive_points, Treasure.points_for(3).x)
	assert_eq(loop.phase, RunLoop.Phase.BETWEEN)

	# Dive 2: grab the 4-dot with a power_cell, then black out carrying it.
	loop.resolver.conveyor.power_cells = 1
	assert_true(loop.begin_dive())
	assert_eq(loop.resolver.conveyor.power_cells, 1, "Power Cells carry over")
	_play(loop, TurnAction.propellers(5, 0, Direction.DOWN, 2), "descend")
	assert_eq(loop.resolver.depth, 2)
	_play(loop, TurnAction.salvage(_slot_of(loop, SALVAGE), 1, true), "pick up with a Power Cell")
	loop.resolver.o2 = 2
	var report := _play(loop, TurnAction.flush(5), "last breath")
	assert_eq(report.outcome, TurnResolver.OUTCOME_BLACKOUT)
	loop.end_dive()
	assert_eq(loop.state.archive_points, Treasure.points_for(3).x, "a blackout banks nothing")
	assert_eq(loop.phase, RunLoop.Phase.BETWEEN, "and opens no bench")
	assert_true(loop.trench.tile_at(loop.trench.length()).is_lost_loot)

	# Dive 3: recover the Ruin Stack and winch it home to meet the quota.
	loop.resolver.conveyor.power_cells = 1
	assert_true(loop.begin_dive())
	_play(loop, TurnAction.propellers(5, 0, Direction.DOWN, 2), "descend")
	var stack_depth := loop.trench.length()
	assert_eq(loop.resolver.depth, stack_depth)
	_play(loop, TurnAction.salvage(_slot_of(loop, SALVAGE), 1, true), "recover the stack")
	assert_eq(loop.resolver.backpack_slots_used(), 1)
	_play(loop, TurnAction.tow_cable(_slot_of(loop, TOW), 0, stack_depth), "winch")
	assert_true(loop.resolver.extracted)
	loop.end_dive()
	assert_true(BenchHelper.bank_all_loop(loop))
	assert_gte(loop.state.archive_points, 18)
	assert_eq(loop.phase, RunLoop.Phase.WON)
	assert_false(loop.begin_dive())


const FULL_RUN_SEED := 8


func test_req_ui_018_scripted_five_strata_run_clean() -> void:
	var session := GameSession.new(FULL_RUN_SEED)
	session.start_stratum_run(FULL_RUN_SEED)
	var bot := DemoBot.new(session)
	var visited := {}
	var label := ""
	var guard := 0
	while guard < 6000:
		visited[session.run.state.stratum_index] = true
		label = bot.step()
		if label == DemoBot.DONE or label == DemoBot.STUCK:
			break
		guard += 1
	assert_eq(label, DemoBot.DONE, "the bot never stalls")
	assert_eq(visited.keys(), [1, 2, 3, 4, 5], "every stratum is played once, in order")
	assert_true(session.won(), "the last stratum is won")
	assert_true(session.run.run_over, "and the run ends")
