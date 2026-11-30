extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")


func _trench_with_current(rows: int, at_depth: int, direction: int, strength: int) -> TrenchGraph:
	var g := TrenchGraph.new()
	for depth in range(1, rows + 1):
		if depth == at_depth:
			g.add_row(TrenchTile.with_current(direction, strength))
		else:
			g.add_row(TrenchTile.plain())
	return g


func test_up_current_pushes_one_tile_for_free():
	var tr := Factory.resolver_on(_trench_with_current(24, 6, Direction.UP, 1), 6)
	tr.resolve_environment()
	assert_eq(tr.depth, 5)


func test_down_current_pushes_two_tiles_ignoring_weight():
	var tr := Factory.resolver_on(_trench_with_current(24, 10, Direction.DOWN, 2), 10)
	tr.set_carried(Factory.weighted(6))
	tr.resolve_environment()
	assert_eq(tr.depth, 12)


func test_plain_tile_does_not_move_the_player():
	var tr := Factory.resolver_on(Factory.straight(24), 10)
	tr.resolve_environment()
	assert_eq(tr.depth, 10)


func test_current_push_stops_at_trench_end():
	var tr := Factory.resolver_on(_trench_with_current(24, 23, Direction.DOWN, 2), 23)
	tr.resolve_environment()
	assert_eq(tr.depth, 24)


func test_current_pushing_to_the_sub_extracts():
	var tr := Factory.resolver_on(_trench_with_current(24, 2, Direction.UP, 2), 2)
	tr.resolve_environment()
	assert_eq(tr.depth, 0)
	assert_true(tr.extracted)


func test_current_does_not_chain_into_a_second_current():
	var g := TrenchGraph.new()
	for depth in range(1, 11):
		match depth:
			5: g.add_row(TrenchTile.with_current(Direction.DOWN, 1))
			6: g.add_row(TrenchTile.with_current(Direction.UP, 2))
			_: g.add_row(TrenchTile.plain())
	var tr := Factory.resolver_on(g, 5)
	tr.resolve_environment()
	assert_eq(tr.depth, 6, "lands on the second current but is not pushed again")


func test_tow_cable_onto_up_current_clears_four_rows_in_one_turn():
	# GDD §3 worked example: Depth 9, Tow Cable at S=5 ascends 3, then ↑1 at depth 6.
	var tr := Factory.resolver_on(_trench_with_current(24, 6, Direction.UP, 1), 9)
	tr.set_carried(Factory.weighted(2))
	tr.conveyor.slots = [
		ConveyorState.ID_SALVAGE, ConveyorState.ID_REBREATHER, ConveyorState.ID_SONAR,
		ConveyorState.ID_PROPELLERS, ConveyorState.ID_TOW,
	] as Array[String]
	assert_true(tr.play_tow_cable(5, 0, 3))
	tr.resolve_environment()
	assert_eq(tr.depth, 5)


func _trench_with_vent(rows: int, at_depth: int) -> TrenchGraph:
	var g := TrenchGraph.new()
	for depth in range(1, rows + 1):
		g.add_row(TrenchTile.vent() if depth == at_depth else TrenchTile.plain())
	return g


func test_active_vent_restores_two_o2():
	var tr := Factory.resolver_on(_trench_with_vent(24, 12), 12)
	tr.o2 = 20
	tr.resolve_environment()
	assert_eq(tr.o2, 22)


func test_vent_o2_is_capped_at_max():
	var tr := Factory.resolver_on(_trench_with_vent(24, 12), 12)
	tr.o2 = 24
	tr.resolve_environment()
	assert_eq(tr.o2, TurnResolver.MAX_O2)


func test_vent_adds_one_temp_weight_for_the_next_turn_only():
	var tr := Factory.resolver_on(_trench_with_vent(24, 12), 12)
	tr.set_carried(Factory.weighted(2))
	assert_eq(tr.total_weight(), 2)
	tr.resolve_environment()
	assert_eq(tr.total_weight(), 3, "vent weight applies on the following turn")
	# Next turn: Propellers S=5 now moves 5-3 = 2, not 3.
	assert_false(tr.play_propellers(5, 0, Direction.DOWN, 3))
	assert_true(tr.play_propellers(5, 0, Direction.DOWN, 2))
	tr.resolve_environment() # landed on a plain tile: temp weight expires
	assert_eq(tr.total_weight(), 2)


func test_vent_temp_weight_does_not_change_o2_drain():
	var tr := Factory.resolver_on(_trench_with_vent(24, 12), 12)
	tr.set_carried(Factory.weighted(2))
	var before := tr.turn_o2_drain()
	tr.resolve_environment()
	assert_eq(tr.turn_o2_drain(), before)


func test_vent_goes_dormant_for_the_rest_of_the_dive():
	var tr := Factory.resolver_on(_trench_with_vent(24, 12), 12)
	tr.o2 = 10
	tr.resolve_environment()
	assert_eq(tr.o2, 12)
	tr.resolve_environment()
	assert_eq(tr.o2, 12, "dormant vent gives nothing the second time")
	assert_eq(tr.total_weight(), 0, "and no new temp weight")


func test_vents_reactivate_at_the_start_of_the_next_dive():
	var tr := Factory.resolver_on(_trench_with_vent(24, 12), 12)
	tr.o2 = 10
	tr.resolve_environment()
	tr.start_dive()
	tr.depth = 12
	tr.o2 = 10
	tr.resolve_environment()
	assert_eq(tr.o2, 12)


func _trench_with_cache(rows: int, at_depth: int) -> TrenchGraph:
	var g := TrenchGraph.new()
	for depth in range(1, rows + 1):
		var tile := TrenchTile.plain()
		tile.has_gadget_cache = depth == at_depth
		g.add_row(tile)
	return g


func test_ending_a_turn_on_a_gadget_cache_announces_one_draw_and_empties_the_cache():
	var g := _trench_with_cache(12, 6)
	var tr := Factory.resolver_on(g, 6)
	var draws := []
	tr.gadgets_drawn.connect(func(draw_count, keep_count): draws.append([draw_count, keep_count]))
	tr.resolve_environment()
	assert_eq(draws, [[1, 1]])
	assert_false(g.tile_at(6, []).has_gadget_cache)
	tr.resolve_environment()
	assert_eq(draws.size(), 1, "a cache pays out once")


func test_a_cache_feeds_the_hand_through_the_deck():
	var tr := Factory.resolver_on(_trench_with_cache(12, 6), 6)
	GadgetDeck.new(2).attach(tr)
	tr.resolve_environment()
	assert_eq(tr.run.hand.current_offer().size(), 1)
	assert_true(tr.run.hand.choose([0] as Array[int]))
	assert_eq(tr.run.hand.gadgets.size(), 1)


func test_passing_over_a_cache_does_not_collect_it():
	var g := _trench_with_cache(12, 6)
	var tr := Factory.resolver_on(g, 4)
	var draws := []
	tr.gadgets_drawn.connect(func(draw_count, keep_count): draws.append(draw_count))
	assert_true(tr.play_propellers(5, 0, Direction.DOWN, 4)) # depth 8, past the cache
	tr.resolve_environment()
	assert_eq(draws, [])
	assert_true(g.tile_at(6, []).has_gadget_cache)


func test_a_cache_does_not_disturb_oxygen_or_position():
	var tr := Factory.resolver_on(_trench_with_cache(12, 6), 6)
	tr.o2 = 17
	tr.resolve_environment()
	assert_eq(tr.o2, 17)
	assert_eq(tr.depth, 6)
