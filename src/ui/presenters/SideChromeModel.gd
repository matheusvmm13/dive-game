class_name SideChromeModel
extends RefCounted

## The figures on the two side rails of the play column, read from the HUD and ledger
## models (so the rules and the numbers stay exactly what they were): the left rail has
## the dive, a tall oxygen bar with its figure and next drain, and the backpack; the right
## rail the Brass Ledger's gold over the quota. Figures only, no words.

var dive_text: String
var o2_text: String
var drain_text: String
var backpack_text: String
var o2_cells: int
## Cells drawn solid (what is left, or what a previewed turn would leave).
var o2_filled: int
## Cells a previewed turn would drain, flashing between the solid cells and the old level.
var o2_preview_cells: int
var o2_fatal: bool
var ledger_current: String
var ledger_target: String
var ledger_unknown: bool


static func from(hud: HudModel, bar: O2BarModel, ledger: LedgerModel) -> SideChromeModel:
	var model := SideChromeModel.new()
	model.dive_text = "%d/%d" % [hud.dive, hud.dives]
	model.o2_cells = maxi(bar.max_o2, 1)
	model.o2_filled = bar.after
	model.o2_preview_cells = maxi(bar.current - bar.after, 0)
	model.o2_fatal = bar.fatal
	model.o2_text = "%d" % bar.after
	model.drain_text = "-%d" % hud.drain
	model.backpack_text = "%d/%d" % [hud.backpack_used, TurnResolver.BACKPACK_SLOTS]
	var gold := roundi(ledger.gold_points())
	model.ledger_current = "%d" % gold if ledger.ghost_known == 0 else "%d+%d" % [gold, ledger.ghost_known]
	model.ledger_target = "%d" % ledger.quota
	model.ledger_unknown = ledger.unknown_count > 0
	return model
