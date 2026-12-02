class_name FeedbackCues
extends RefCounted

## What a resolved turn should look, sound and feel like, as plain cues. The
## feedback scene maps cues to SFX, particles and haptics; nothing here plays.

const SHIFT := 0
const MOVE := 1
const CURRENT := 2
const GRAB := 3
const DROP := 4
const O2_RESTORE := 5
const SCAN := 6
const GADGET := 7
const DRAW := 8
const LOW_OXYGEN := 9
const BLACKOUT := 10
const EXTRACT := 11
const DENIED := 12
const BATTERY := 13

## Vibration length in milliseconds per cue (0 = none).
const HAPTIC_MS := {
	SHIFT: 15, MOVE: 10, CURRENT: 20, GRAB: 35, DROP: 25, O2_RESTORE: 20, SCAN: 0,
	GADGET: 25, DRAW: 30, LOW_OXYGEN: 40, BLACKOUT: 120, EXTRACT: 60, DENIED: 40, BATTERY: 15,
}


static func for_turn(action: TurnAction, report: TurnReport, depth_before: int) -> Array[int]:
	var cues: Array[int] = []
	if not report.legal:
		cues.append(DENIED)
		return cues
	cues.append(SHIFT)
	match action.kind:
		TurnAction.Kind.PROPELLERS, TurnAction.Kind.TOW_CABLE:
			if report.depth_after_action != depth_before:
				cues.append(MOVE)
		TurnAction.Kind.SALVAGE:
			cues.append(GRAB if action.pick_up else DROP)
		TurnAction.Kind.REBREATHER:
			cues.append(O2_RESTORE)
		TurnAction.Kind.SONAR:
			cues.append(SCAN)
		TurnAction.Kind.FLUSH:
			if ConveyorState.earns_power_cell(action.slot):
				cues.append(BATTERY)
	if report.pushed_by_current != 0:
		cues.append(CURRENT)
	if action.gadget_id != "":
		cues.append(GADGET)
	if not report.gadget_draws.is_empty():
		cues.append(DRAW)
	match report.outcome:
		TurnResolver.OUTCOME_EXTRACTED:
			cues.append(EXTRACT)
		TurnResolver.OUTCOME_BLACKOUT:
			cues.append(BLACKOUT)
		_:
			if OxygenAlert.level(report.o2) == OxygenAlert.CRITICAL:
				cues.append(LOW_OXYGEN)
	return cues


static func haptic_ms(cue: int) -> int:
	return HAPTIC_MS[cue]
