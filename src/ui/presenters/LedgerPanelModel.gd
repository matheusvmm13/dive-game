class_name LedgerPanelModel
extends RefCounted

## What the left desktop companion shows: the same Brass Ledger numbers as the dive
## HUD (one LedgerModel, never recomputed), the dive / depth / quota brief, and a
## breakdown of the relics in the pack. Read-only and scene-free.

const MAX_ROWS := 6

class Row:
	extends RefCounted
	var dots: int
	var numeral: String
	var points: String
	var known: bool
	var stacked: bool

var ledger: LedgerModel
var dive_label: String = ""
var depth_label: String = ""
var quota_label: String = ""
var banked_label: String = ""
var relics: Array[Row] = []
## Carried relics that did not fit in `relics`.
var more: int = 0
var total_label: String = ""


static func from(session: GameSession) -> LedgerPanelModel:
	var model := LedgerPanelModel.new()
	var state := session.run.state
	match session.screen:
		GameSession.SCREEN_DIVING:
			model.ledger = LedgerModel.for_dive(session)
		GameSession.SCREEN_WORKBENCH:
			model.ledger = LedgerModel.for_press(session)
		_:
			model.ledger = LedgerModel.for_level(session)
	model.dive_label = "DIVE %d/%d" % [state.dive_number, state.level.dives]
	model.depth_label = "DEPTH %d" % session.run.trench.length()
	model.quota_label = "QUOTA %d RP" % state.level.quota
	model.banked_label = "%d/%d RP" % [state.research_points, state.level.quota]
	var carried := session.resolver().carried
	for i in mini(carried.size(), MAX_ROWS):
		model.relics.append(_row(carried[i]))
	model.more = maxi(carried.size() - MAX_ROWS, 0)
	model.total_label = _total(model.ledger, carried.size())
	return model


static func range_label(dots: int) -> String:
	var range: Vector2i = Treasure.POINT_RANGES[dots]
	return "%d-%d RP?" % [range.x, range.y]


static func _row(treasure: Treasure) -> Row:
	var row := Row.new()
	row.dots = treasure.dots
	row.numeral = TileBadges.roman(treasure.dots)
	row.known = treasure.known
	row.stacked = treasure.stacked
	row.points = "%d RP" % treasure.points if treasure.known else range_label(treasure.dots)
	return row


static func _total(ledger: LedgerModel, count: int) -> String:
	if count == 0:
		return "PACK EMPTY"
	if ledger.ghost_is_range:
		return "PACK +%d-%d RP?" % [ledger.ghost_min, ledger.ghost_max]
	return "PACK +%d RP" % ledger.ghost_known
