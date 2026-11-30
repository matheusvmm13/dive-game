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

const FILLS := {
	NONE: Color(0, 0, 0, 0),
	SAFE: Color(0.18, 0.83, 0.75, 0.55),
	DANGER: Color(0.98, 0.75, 0.14, 0.55),
	FATAL: Color(0.94, 0.27, 0.27, 0.65),
}


static func classify(report: TurnReport) -> int:
	if not report.legal:
		return NONE
	if report.outcome == TurnResolver.OUTCOME_EXTRACTED:
		return SAFE
	if report.outcome == TurnResolver.OUTCOME_BLACKOUT or report.o2 <= 0:
		return FATAL
	return SAFE if report.o2 >= SAFE_MIN_O2 else DANGER


static func fill(highlight: int) -> Color:
	return FILLS[highlight]
