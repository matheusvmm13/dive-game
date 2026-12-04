class_name JuiceTable
extends RefCounted

## ART_BIBLE 12 as data: one row for each event, with its motion, its particles and its camera
## shake. `events_for` lists the events that a resolved turn raises; the screens read the rows and
## play them. The motion toggle off removes every particle and shake; the shake toggle off removes
## only the shakes (`MotionSetting`). M7 slice S7-04 tunes the numbers.

const CARD_PLAY := &"card_play"
const BELT_SLIDE := &"belt_slide"
const FLUSH := &"flush"
const CELL_GAIN := &"power_cell_gain"
const CELL_SPEND := &"power_cell_spend"
const TOOL_PLAY := &"tool_play"
const HOP := &"hop"
const LAND := &"land"
const RELIC_PICKUP := &"relic_pickup"
const SCAN := &"scan"
const SCAN_BLOCKED := &"scan_blocked"
const TIER_REVEAL := &"tier_reveal"
const CORAL_SMASH := &"coral_smash"
const VENT_HISS := &"vent_hiss"
const CURRENT_PUSH := &"current_push"
const CABLE_TUG := &"cable_snag_tug"
const TOXIC_HISS := &"toxic_pocket_hiss"
const CASE_OPEN := &"sealed_case_open"
const LOW_O2 := &"low_o2_alarm"
const BLACKOUT := &"blackout"
const SURFACE := &"surface"
const ARCHIVE_STAMP := &"archive_stamp"
const SCRAP := &"scrap"
const BENCH_CONFIRM := &"bench_confirm"
const QUOTA_STAMP := &"quota_met_stamp"
const UI_MOVE := &"ui_move"
const CODEX_NEW := &"codex_new"

## motion: what moves. particles: {kind, count} (kind is the colour name of the burst, or
## "bubbles"). shake: pixels of camera shake (0 = none). screen: where it plays now.
const ROWS := {
	CARD_PLAY: {"motion": "The cartridge arcs to the character", "particles": {"kind": "bubbles", "count": 10}, "shake": 0.0, "screen": "dive"},
	BELT_SLIDE: {"motion": "Cartridges slide right, one bounce", "particles": {}, "shake": 0.0, "screen": "dive"},
	FLUSH: {"motion": "The cartridge drops through its hatch and returns to Slot 1", "particles": {"kind": "bubbles", "count": 4}, "shake": 0.0, "screen": "dive"},
	CELL_GAIN: {"motion": "A cell pops in on the rack", "particles": {"kind": "gold", "count": 3}, "shake": 0.0, "screen": "dive"},
	CELL_SPEND: {"motion": "The cell leaves the rack", "particles": {"kind": "gold", "count": 3}, "shake": 0.0, "screen": "dive"},
	TOOL_PLAY: {"motion": "Tool frames", "particles": {"kind": "bubbles", "count": 6}, "shake": 0.0, "screen": "dive"},
	HOP: {"motion": "Rise and fall", "particles": {"kind": "bubbles", "count": 2}, "shake": 0.0, "screen": "dive"},
	LAND: {"motion": "Duck squash", "particles": {"kind": "bubbles", "count": 10}, "shake": 2.0, "screen": "dive"},
	RELIC_PICKUP: {"motion": "Collect frames, the relic goes to the satchel", "particles": {"kind": "gold", "count": 6}, "shake": 0.0, "screen": "dive"},
	SCAN: {"motion": "The ring sweeps out", "particles": {"kind": "gold", "count": 0}, "shake": 0.0, "screen": "dive"},
	SCAN_BLOCKED: {"motion": "The orb flickers and stays hidden", "particles": {}, "shake": 0.0, "screen": "dive"},
	TIER_REVEAL: {"motion": "The badge settles with one bounce", "particles": {"kind": "gold", "count": 3}, "shake": 0.0, "screen": "dive"},
	CORAL_SMASH: {"motion": "Smash frames, the coral breaks", "particles": {"kind": "brass", "count": 6}, "shake": 2.0, "screen": "dive"},
	VENT_HISS: {"motion": "The steam column surges", "particles": {"kind": "parchment", "count": 6}, "shake": 0.0, "screen": "dive"},
	CURRENT_PUSH: {"motion": "The character slides", "particles": {"kind": "current", "count": 6}, "shake": 0.0, "screen": "dive"},
	CABLE_TUG: {"motion": "The cable snaps tight", "particles": {}, "shake": 2.0, "screen": "dive"},
	TOXIC_HISS: {"motion": "The pocket bursts", "particles": {"kind": "sage", "count": 6}, "shake": 0.0, "screen": "dive"},
	CASE_OPEN: {"motion": "Three frames", "particles": {"kind": "gold", "count": 3}, "shake": 0.0, "screen": "dive"},
	LOW_O2: {"motion": "The O2 pipe flashes amber", "particles": {"kind": "bubbles", "count": 12}, "shake": 0.0, "screen": "dive"},
	BLACKOUT: {"motion": "Drown frames, the screen fades to ink", "particles": {"kind": "bubbles", "count": 14}, "shake": 3.0, "screen": "dive"},
	SURFACE: {"motion": "The character rises to the submarine", "particles": {"kind": "bubbles", "count": 16}, "shake": 0.0, "screen": "dive"},
	ARCHIVE_STAMP: {"motion": "The stamp slams on the log", "particles": {"kind": "parchment", "count": 6}, "shake": 2.0, "screen": "bench"},
	SCRAP: {"motion": "The relic drops into a bin", "particles": {"kind": "bubbles", "count": 3}, "shake": 0.0, "screen": "bench"},
	BENCH_CONFIRM: {"motion": "Brass lever pulls", "particles": {}, "shake": 0.0, "screen": "bench"},
	QUOTA_STAMP: {"motion": "A big stamp slams", "particles": {"kind": "gold", "count": 8}, "shake": 3.0, "screen": "bench"},
	UI_MOVE: {"motion": "The focus frame slides", "particles": {}, "shake": 0.0, "screen": "all"},
	CODEX_NEW: {"motion": "A silhouette flips to its sprite", "particles": {"kind": "gold", "count": 4}, "shake": 0.0, "screen": "codex"},
}

const LAND_SHAKE_MIN_ROWS := 2
const LAND_SHAKE_PX := {2: 1.0, 3: 2.0, 4: 3.0}


static func ids() -> Array[StringName]:
	var found: Array[StringName] = []
	for key in ROWS:
		found.append(key)
	return found


static func row(event: StringName) -> Dictionary:
	return ROWS.get(event, {})


## Shake of an event in pixels, with the drop height for a landing (1 px at 2 rows to 3 px at 4).
static func shake_px(event: StringName, rows: int = 0) -> float:
	if event == LAND:
		return LAND_SHAKE_PX.get(clampi(rows, 0, 4), 0.0) if rows >= LAND_SHAKE_MIN_ROWS else 0.0
	return float(row(event).get("shake", 0.0))


## The events that a resolved turn raises, in play order. `rows` is how many rows the diver
## moved, `landed_on` the tile id it ended on (empty when it did not move), `power_cells_before`
## the rack before the turn.
static func events_for(report: TurnReport, cues: Array[int], action: TurnAction, rows: int, landed_on: StringName, power_cells_before: int) -> Array[StringName]:
	var events: Array[StringName] = []
	if report == null or not report.legal:
		return events
	if action != null and action.tool_id != "":
		events.append(TOOL_PLAY)
	else:
		events.append(CARD_PLAY)
		events.append(BELT_SLIDE)
	if action != null and action.kind == TurnAction.Kind.FLUSH:
		events.append(FLUSH)
	if report.power_cells > power_cells_before:
		events.append(CELL_GAIN)
	elif report.power_cells < power_cells_before:
		events.append(CELL_SPEND)
	if rows >= 1:
		events.append(HOP if rows < 2 else LAND)
		if rows < 2:
			events.append(LAND)
	if cues.has(FeedbackCues.GRAB):
		events.append(RELIC_PICKUP)
	if cues.has(FeedbackCues.SCAN):
		events.append(SCAN)
	if report.revealed_count > 0:
		events.append(TIER_REVEAL)
	if cues.has(FeedbackCues.CURRENT):
		events.append(CURRENT_PUSH)
	match landed_on:
		&"coral":
			events.append(CORAL_SMASH)
		&"vent":
			events.append(VENT_HISS)
		&"cable_snag":
			events.append(CABLE_TUG)
		&"toxic_pocket":
			events.append(TOXIC_HISS)
		&"sealed_case":
			events.append(CASE_OPEN)
	if cues.has(FeedbackCues.LOW_OXYGEN):
		events.append(LOW_O2)
	if cues.has(FeedbackCues.BLACKOUT):
		events.append(BLACKOUT)
	elif cues.has(FeedbackCues.EXTRACT):
		events.append(SURFACE)
	return events
