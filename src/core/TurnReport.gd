class_name TurnReport
extends RefCounted

## What a turn did (or, for a preview, would do). `after` is the dive as it stands
## after the turn; for a preview that is the clone.

const REASON_DIVE_OVER := "dive_over"
const REASON_GADGET := "gadget"
const REASON_CARD := "card"
const REASON_POWER_CELLS := "power_cells"
const REASON_FLUSH := "flush"
const REASON_TARGET := "bad_target"

var legal: bool = true
var reason: String = ""
## Why the card was refused, in words (empty when it was not a card refusal).
var detail: String = ""

## Where the card left the diver, before tile triggers (the preview's "range").
var depth_after_action: int = 0
var depth: int = 0
var pushed_by_current: int = 0
var o2: int = 0
## Oxygen a Rebreather play actually restored (after the Max O2 cap), before the
## next turn's drain; 0 for every other card. `o2` is the net of this and the drain.
var o2_restored: int = 0
## Oxygen the next turn's drain took at the end of this turn.
var o2_drain: int = 0
var outcome: String = TurnResolver.OUTCOME_OK
var power_cells: int = 0
var revealed_count: int = 0
var gadget_draws: Array[Vector2i] = []

var after: TurnResolver = null


static func illegal(why: String, state: TurnResolver, why_detail: String = "") -> TurnReport:
	var report := TurnReport.new()
	report.legal = false
	report.reason = why
	report.detail = why_detail
	report.after = state
	return report
