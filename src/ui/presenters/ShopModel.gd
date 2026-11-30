class_name ShopModel
extends RefCounted

## Rows for the submarine intermission screen.


class UpgradeRow:
	var card_id: String
	## Cost of the next upgrade, or -1 when none are left.
	var cost: int
	var upgraded: bool
	var affordable: bool


class GearRow:
	var gear_id: String
	var cost: int
	var owned: bool
	var affordable: bool


static func upgrades(state: RunState) -> Array[UpgradeRow]:
	var rows: Array[UpgradeRow] = []
	var cost := Shop.upgrade_cost(state)
	for id in ConveyorState.DEFAULT_ORDER:
		var row := UpgradeRow.new()
		row.card_id = id
		row.cost = cost
		row.upgraded = state.level_of(id) >= RunState.LEVEL_II
		row.affordable = not row.upgraded and cost != -1 and state.banked_points >= cost
		rows.append(row)
	return rows


static func gear(state: RunState, offers: Array[String]) -> Array[GearRow]:
	var rows: Array[GearRow] = []
	for id in offers:
		var row := GearRow.new()
		row.gear_id = id
		row.cost = PassiveGear.COSTS[id]
		row.owned = state.has_gear(id)
		row.affordable = not row.owned and state.banked_points >= row.cost
		rows.append(row)
	return rows
