class_name CharacterMotion
extends RefCounted

## Turns a resolved turn into the list of character states that play (ART_BIBLE 5.2 and
## 5.3). It reads only the turn report, the cues and what the diver landed on; the core
## never sees it. The timings are first values for the owner to tune.

const HOP_RISE := 0.35
const HOP_FALL := 0.35
const DIVE_PER_ROW := 0.3
const DIVE_STRETCH := 1.25
const ARC_MIN := 24.0
const ARC_FACTOR := 0.4

const IDLE := &"idle"
const HOP := &"hop"
const FALL := &"fall"
const LAND := &"land"
const TOOL := &"tool"
const HURT := &"hurt"
const SPIN := &"spin"
const SMASH := &"smash"
const DROWN := &"drown"
const COLLECT := &"collect"

const STATES: Array[StringName] = [IDLE, HOP, FALL, LAND, TOOL, HURT, SPIN, SMASH, DROWN, COLLECT]

const HAZARD_TILES: Array[StringName] = [&"toxic_pocket", &"vent", &"cable_snag"]

## Seconds each one-shot state plays (frames over the speed set in CharacterFrames.tres).
const SECONDS := {
	LAND: 0.24, TOOL: 0.33, HURT: 0.375, SPIN: 0.57, SMASH: 0.43, DROWN: 1.0, COLLECT: 0.73,
}

enum Travel { NONE, HOP, DIVE }


static func state_seconds(state: StringName) -> float:
	return float(SECONDS.get(state, 0.0))


static func arc_height(distance: float) -> float:
	return maxf(ARC_MIN, ARC_FACTOR * distance)


static func travel_kind(rows: int, moved: bool) -> int:
	if rows >= 2:
		return Travel.DIVE
	return Travel.HOP if moved else Travel.NONE


static func travel_seconds(kind: int, rows: int) -> float:
	match kind:
		Travel.HOP:
			return HOP_RISE + HOP_FALL
		Travel.DIVE:
			return DIVE_PER_ROW * rows
	return 0.0


## Bubbles after a landing: the bigger the drop, the bigger the burst.
static func burst_strength(rows: int) -> int:
	return clampi(rows, 1, 4)


## The states that follow the move, in order. A move that landed ends with LAND first.
static func after_states(report: TurnReport, cues: Array[int], moved: bool, landed_on: StringName) -> Array[StringName]:
	var states: Array[StringName] = []
	if report == null or not report.legal:
		return states
	if cues.has(FeedbackCues.GADGET):
		states.append(TOOL)
	if moved:
		states.append(LAND)
	if cues.has(FeedbackCues.GRAB):
		states.append(COLLECT)
	if landed_on == &"coral":
		states.append(SMASH)
	elif HAZARD_TILES.has(landed_on):
		states.append(HURT)
	if cues.has(FeedbackCues.BLACKOUT):
		states.append(DROWN)
	elif cues.has(FeedbackCues.EXTRACT):
		states.append(SPIN)
	return states
