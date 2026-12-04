class_name PreviewHighlights
extends RefCounted

## Tap-to-Preview tile colouring from a previewed turn (GDD §5): cyan when 6+
## oxygen remains, amber for 1-5, red for a blackout. Reaching the submarine is
## always safe; a refused play gets no highlight.

const NONE := 0
const SAFE := 1
const DANGER := 2
const FATAL := 3

const SAFE_MIN_O2 := 6

static func classify(report: TurnReport) -> int:
	if not report.legal:
		return NONE
	if report.outcome == TurnResolver.OUTCOME_EXTRACTED:
		return SAFE
	if report.outcome == TurnResolver.OUTCOME_BLACKOUT or report.o2 <= 0:
		return FATAL
	return SAFE if report.o2 >= SAFE_MIN_O2 else DANGER
