extends GutTest

const PROPS := ConveyorState.ID_PROPELLERS
const TOW := ConveyorState.ID_TOW


func _state(points: int) -> RunState:
	var state := RunState.new()
	state.dive_number = 1
	state.banked_points = points
	return state


func test_each_card_lists_the_next_upgrade_cost_and_affordability():
	var rows := ShopModel.upgrades(_state(10))
	assert_eq(rows.size(), 5)
	var props: ShopModel.UpgradeRow = rows.filter(func(r): return r.card_id == PROPS)[0]
	assert_eq(props.cost, 8)
	assert_true(props.affordable)
	var poor := ShopModel.upgrades(_state(7))
	assert_false(poor[0].affordable)


func test_costs_rise_with_each_purchase_and_upgraded_cards_are_marked():
	var state := _state(100)
	Shop.upgrade_card(state, PROPS)
	var rows := ShopModel.upgrades(state)
	var props: ShopModel.UpgradeRow = rows.filter(func(r): return r.card_id == PROPS)[0]
	var tow: ShopModel.UpgradeRow = rows.filter(func(r): return r.card_id == TOW)[0]
	assert_true(props.upgraded)
	assert_false(props.affordable, "already Level II")
	assert_eq(tow.cost, 12)


func test_no_upgrade_is_available_after_three():
	var state := _state(500)
	Shop.upgrade_card(state, PROPS)
	Shop.upgrade_card(state, TOW)
	Shop.upgrade_card(state, ConveyorState.ID_SALVAGE)
	for row in ShopModel.upgrades(state):
		if not row.upgraded:
			assert_false(row.affordable)
			assert_eq(row.cost, -1)


func test_gear_rows_show_price_ownership_and_affordability():
	var state := _state(9)
	state.gear.append(PassiveGear.SALVAGE_MAGNET)
	var offers: Array[String] = [PassiveGear.TITANIUM_FINS, PassiveGear.AUX_O2_TANK, PassiveGear.SALVAGE_MAGNET]
	var rows := ShopModel.gear(state, offers)
	assert_eq(rows.size(), 3)
	assert_eq([rows[0].cost, rows[0].affordable, rows[0].owned], [8, true, false])
	assert_eq([rows[1].cost, rows[1].affordable], [10, false])
	assert_true(rows[2].owned)
	assert_false(rows[2].affordable)
