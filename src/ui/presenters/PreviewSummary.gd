class_name PreviewSummary
extends RefCounted

## What a previewed turn would do, as a few short chips ("DEPTH 0>3", "O2 24>21",
## "RELIC +1") so the player sees the cost before confirming. Built from the same
## TurnReport the highlights use; the most important chips come first and at most
## MAX_CHIPS are shown.

const GOOD := 0
const WARN := 1
const BAD := 2
const INFO := 3

const MAX_CHIPS := 4


class Chip:
	var text: String
	var tone: int

	func _init(label: String, kind: int) -> void:
		text = label
		tone = kind


static func chips(before: TurnResolver, report: TurnReport, action: TurnAction = null) -> Array[Chip]:
	var found: Array[Chip] = []
	if not report.legal:
		found.append(Chip.new(DisplayNames.reason(report.reason).to_upper(), BAD))
		return found
	match report.outcome:
		TurnResolver.OUTCOME_EXTRACTED:
			found.append(Chip.new("SURFACE", GOOD))
		TurnResolver.OUTCOME_BLACKOUT:
			found.append(Chip.new("BLACKOUT", BAD))
	if action != null and action.kind == TurnAction.Kind.FLUSH:
		if not ConveyorState.earns_power_cell(action.slot):
			found.append(Chip.new("CYCLE", INFO))
		elif FlushLabels.power_cell_wasted(action.slot, before.conveyor):
			found.append(Chip.new("POWER CELLS FULL", WARN))
	if report.depth != before.depth and report.outcome != TurnResolver.OUTCOME_EXTRACTED:
		found.append(Chip.new("DEPTH %d>%d" % [before.depth, report.depth], INFO))
	if report.outcome != TurnResolver.OUTCOME_EXTRACTED and action != null and action.kind == TurnAction.Kind.REBREATHER:
		if report.o2_restored > 0:
			found.append(Chip.new("BREATHE +%d" % report.o2_restored, GOOD))
		found.append(Chip.new("DRAIN -%d" % report.o2_drain, BAD))
	if report.outcome != TurnResolver.OUTCOME_EXTRACTED:
		found.append(Chip.new("O2 %d>%d" % [before.o2, report.o2], _air_tone(report)))
	var relics := report.after.carried.size() - before.carried.size()
	if relics != 0:
		found.append(Chip.new("RELIC %s%d" % ["+" if relics > 0 else "-", absi(relics)], GOOD if relics > 0 else INFO))
	var power_cells := report.power_cells - before.conveyor.power_cells
	if power_cells != 0:
		found.append(Chip.new("POWER CELL %s%d" % ["+" if power_cells > 0 else "-", absi(power_cells)], INFO))
	if report.revealed_count > 0:
		found.append(Chip.new("REVEAL %d" % report.revealed_count, INFO))
	if report.pushed_by_current > 0:
		found.append(Chip.new("CURRENT +%d" % report.pushed_by_current, INFO))
	if not report.gadget_draws.is_empty():
		found.append(Chip.new("DRAW GADGET", GOOD))
	return found.slice(0, MAX_CHIPS)


static func _air_tone(report: TurnReport) -> int:
	if report.outcome == TurnResolver.OUTCOME_BLACKOUT or report.o2 <= 0:
		return BAD
	return GOOD if report.o2 >= PreviewHighlights.SAFE_MIN_O2 else WARN
