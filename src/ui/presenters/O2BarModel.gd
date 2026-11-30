class_name O2BarModel
extends RefCounted

## The oxygen gauge while previewing: solid remaining oxygen plus the segment
## the turn would drain (GDD §5: "18 -> 15 O2").

var current: int
var after: int
var max_o2: int
var drain: int
var fatal: bool


static func from(o2_now: int, max_value: int, report: TurnReport) -> O2BarModel:
	var bar := O2BarModel.new()
	bar.current = o2_now
	bar.max_o2 = max_value
	if report.legal:
		bar.after = maxi(report.o2, 0)
		bar.drain = report.o2_drain
		bar.fatal = report.outcome == TurnResolver.OUTCOME_BLACKOUT
	else:
		bar.after = o2_now
		bar.drain = 0
		bar.fatal = false
	return bar
