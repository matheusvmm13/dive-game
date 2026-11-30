extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")

const PROPS := ConveyorState.ID_PROPELLERS
const TOW := ConveyorState.ID_TOW
const SALVAGE := ConveyorState.ID_SALVAGE


func _slot_of(run: RunLoop, card_id: String) -> int:
	return run.resolver.conveyor.slots.find(card_id) + 1


func _props(run: RunLoop, direction: int, spaces: int, spend: int) -> void:
	assert_true(run.resolver.play_propellers(_slot_of(run, PROPS), spend, direction, spaces), "propellers %d" % spaces)


func _grab(run: RunLoop) -> void:
	assert_true(run.resolver.play_salvage(_slot_of(run, SALVAGE), 0, true), "salvage grab")


## Winch home with whatever Tow Cable strength the conveyor currently offers.
func _climb_home(run: RunLoop) -> void:
	for _turn in 10:
		if run.resolver.extracted:
			return
		var slot := _slot_of(run, TOW)
		var reach := ActionCards.tow_cable_ascend_spaces(slot, run.state.level_of(TOW))
		assert_true(run.resolver.play_tow_cable(slot, 0, mini(reach, run.resolver.depth)))
	fail_test("never reached the submarine")


func test_three_dives_from_first_descent_to_final_quota():
	var tier2 := Treasure.of_tier(2, 8)
	var tier3 := Treasure.of_tier(3, 13)
	var g := Factory.straight(6)
	g.segments[2] = TrenchTile.with_treasure(tier2) # depth 3
	g.segments[4] = TrenchTile.with_treasure(tier3) # depth 5
	var run := RunLoop.new(g)
	run.resolver.conveyor.batteries = 5

	# Dive 1: take the tier 2 and carry it home.
	assert_true(run.begin_dive())
	_props(run, Direction.DOWN, 3, 1)
	_grab(run)
	assert_eq(run.resolver.carried, [tier2] as Array[Treasure])
	_props(run, Direction.UP, 3, 2)
	assert_true(run.resolver.extracted)
	assert_eq(run.end_dive(), TurnResolver.OUTCOME_EXTRACTED)
	assert_eq(run.state.banked_points, 8)
	assert_eq(g.length([]), 5, "the emptied tile collapsed away")

	# Intermission: spend the bank on Twin Turbines.
	assert_true(Shop.is_open(run.state))
	assert_true(Shop.upgrade_card(run.state, PROPS))
	assert_eq(run.state.banked_points, 0)

	# Dive 2: the tier 3 is now at depth 4. Grab it, then black out with it.
	assert_true(run.begin_dive())
	assert_false(Shop.is_open(run.state), "no shopping mid-dive")
	_props(run, Direction.DOWN, 4, 1) # Level II: S=6 moves up to 7
	_grab(run)
	assert_eq(run.resolver.carried, [tier3] as Array[Treasure])
	run.resolver.o2 = 1
	assert_eq(run.resolver.apply_oxygen_drain(), TurnResolver.OUTCOME_BLACKOUT)
	assert_eq(run.end_dive(), TurnResolver.OUTCOME_BLACKOUT)
	assert_eq(run.state.banked_points, 0, "blackout loses the haul, not the bank")
	assert_false(Shop.buy_gear(run.state, PassiveGear.TITANIUM_FINS), "nothing banked to spend")
	assert_eq(g.length([]), 5, "emptied tile collapsed, ruin stack stayed")
	assert_true(g.tile_at(5, []).is_ruin_stack)

	# Dive 3: recover the stack, winch it home, and the run is over.
	assert_true(run.begin_dive())
	_props(run, Direction.DOWN, 5, 1)
	_grab(run)
	assert_eq(run.resolver.carried, [tier3] as Array[Treasure])
	_climb_home(run)
	assert_eq(run.end_dive(), TurnResolver.OUTCOME_EXTRACTED)
	assert_eq(run.state.banked_points, 13)
	assert_true(run.is_complete())
	assert_false(Shop.is_open(run.state), "shop is closed once the run is over")
	assert_false(run.begin_dive())
	assert_eq(run.final_tier(), Quota.DEFEAT, "13 < 45")
