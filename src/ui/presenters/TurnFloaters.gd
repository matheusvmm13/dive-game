class_name TurnFloaters
extends RefCounted

## The little numbers that float up after a committed turn: the air gained or lost
## (the drain included) at the gauge, and relics picked up or dropped at the diver.

const AIR := 0
const DIVER := 1


class Floater:
	var text: String
	var tone: int
	var anchor: int

	func _init(label: String, kind: int, where: int) -> void:
		text = label
		tone = kind
		anchor = where


static func for_turn(report: TurnReport, o2_before: int, relics_before: int) -> Array[Floater]:
	var found: Array[Floater] = []
	if not report.legal:
		return found
	var air := report.o2 - o2_before
	var still_diving := report.outcome != TurnResolver.OUTCOME_EXTRACTED
	if report.o2_restored > 0 and still_diving:
		found.append(Floater.new("O2 +%d" % report.o2_restored, PreviewSummary.GOOD, AIR))
		found.append(Floater.new("O2 -%d" % report.o2_drain, PreviewSummary.BAD, AIR))
	elif air != 0 and still_diving:
		found.append(Floater.new("O2 %s%d" % ["+" if air > 0 else "-", absi(air)], PreviewSummary.GOOD if air > 0 else PreviewSummary.BAD, AIR))
	var relics := report.after.carried.size() - relics_before
	if relics != 0 and report.outcome != TurnResolver.OUTCOME_EXTRACTED:
		found.append(Floater.new("%s%d RELIC" % ["+" if relics > 0 else "-", absi(relics)], PreviewSummary.GOOD if relics > 0 else PreviewSummary.INFO, DIVER))
	return found
