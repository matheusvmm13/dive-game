class_name TutorialCoach
extends RefCounted

## The first-level tutorial as a small state machine: which prompt is showing, what
## it spotlights and whether it restricts input. It only reads the session and is
## told about turns and screen changes, so it is testable without a scene; the
## overlay just draws `prompt()`.
##
## Five lessons, each shown at most once: the belt (Propellers, Slot 3), the slide
## (cards that shift right), the pickup (Salvage, with the oxygen cost of relics),
## low air (turn back), and the between-dive collapse (Dive 2). The belt and pickup
## steps wait for the spotlighted action; the others only teach. Tapping a prompt
## dismisses it; SKIP ends the tutorial. Finishing or skipping saves the flag.

signal changed

enum Step { NONE, BELT, SLIDE, PICKUP, LOW_AIR, COLLAPSE }

const TEXT := {
	Step.BELT: "Slot position = Action Power. Tap Propellers (3) to dive 3 tiles down.",
	Step.SLIDE: "Used cards reset to Slot 1. Unused cards slide right and grow stronger.",
	Step.PICKUP: "Tap Salvage to grab the relic. Warning: Each relic drains -1 Extra Oxygen per turn and slows movement!",
	Step.LOW_AIR: "Air is getting low! Head back to the submarine before hitting 0 O2, or you'll drop everything.",
	Step.COLLAPSE: "Empty tiles vanish between dives, pulling deeper relics closer to the surface.",
}

## Half of the 25 starting oxygen.
const LOW_AIR_O2 := 12
const COLLAPSE_DIVE := 2
const PICKUP_DOTS := 1
const SALVAGE_SLOT := 3


## What the overlay shows for the current step.
class Prompt:
	var step: int
	var text: String
	## Conveyor slot to spotlight (dim everything else), or 0.
	var slot: int = 0
	## Conveyor slots that pulse (the cards that just slid right).
	var pulse_slots: Array[int] = []
	var o2: bool = false
	var submarine: bool = false
	var trench: bool = false
	## Dim the rest of the screen around the spotlight.
	var dim: bool = false
	## While set, only this slot (and `expected_row`) accept taps.
	var expected_slot: int = 0
	var expected_row: int = -1


var session: GameSession
var progress: TutorialProgress

var _active: bool = false
var _current: Prompt = null
var _queue: Array[int] = []
var _shown: Dictionary = {}
var _collapse: CollapsePlan = null


func _init(game: GameSession, store: TutorialProgress = null) -> void:
	session = game
	progress = store


# --- reading ---------------------------------------------------------------------

func is_active() -> bool:
	return _active


func prompt() -> Prompt:
	return _current


## True while a prompt waits for the spotlighted action.
func is_locked() -> bool:
	return _current != null and _current.expected_slot > 0


func permits_slot(slot: int) -> bool:
	return not is_locked() or slot == _current.expected_slot


func permits_row(row: int) -> bool:
	return not is_locked() or (_current.expected_row >= 0 and row == _current.expected_row)


func permits_flush() -> bool:
	return not is_locked()


func permits_tray() -> bool:
	return not is_locked()


## The collapse to animate for the COLLAPSE step; handed over once.
func take_collapse() -> CollapsePlan:
	var plan := _collapse
	_collapse = null
	return plan


# --- driving ---------------------------------------------------------------------

## A level (tutorial or not) just started.
func begin_level() -> void:
	_current = null
	_queue.clear()
	_shown.clear()
	_collapse = null
	_active = session.is_tutorial
	if _active:
		_present(Step.BELT)
	else:
		changed.emit()


## A prompt tap: SKIP ends the tutorial, anywhere else on the prompt dismisses it.
func handle_panel_tap(pos: Vector2) -> bool:
	if _current == null:
		return false
	if UiMetrics.prompt_skip_hit(pos):
		skip()
		return true
	if UiMetrics.prompt_hit(pos):
		dismiss()
		return true
	return false


func dismiss() -> void:
	if _current == null:
		return
	var finished := _current.step
	_current = null
	if finished == Step.COLLAPSE:
		_finish()
	else:
		_advance()


func skip() -> void:
	if _active:
		_finish()


## A committed turn. Prompts that no longer apply are dropped, then the lessons
## this turn unlocked are queued in order.
func on_turn(report: TurnReport) -> void:
	if not _active or not report.legal or session.screen != GameSession.SCREEN_DIVING:
		return
	_current = null
	_queue.clear()
	var dive := session.resolver()
	if _shown.has(Step.BELT) and not _shown.has(Step.SLIDE):
		_queue.append(Step.SLIDE)
	if not _shown.has(Step.PICKUP) and _pickup_ready(dive):
		_queue.append(Step.PICKUP)
	if not _shown.has(Step.LOW_AIR) and _low_air(dive):
		_queue.append(Step.LOW_AIR)
	_advance()


func on_screen(screen: int) -> void:
	if not _active:
		return
	match screen:
		GameSession.SCREEN_DIVING:
			if session.run.state.dive_number == COLLAPSE_DIVE and session.run.last_collapse != null \
					and not _shown.has(Step.COLLAPSE):
				_current = null
				_queue.clear()
				_collapse = session.run.last_collapse
				_present(Step.COLLAPSE)
		GameSession.SCREEN_INTERMISSION:
			_current = null
			_queue.clear()
			changed.emit()
		GameSession.SCREEN_RESULT:
			_finish()


# --- internals ------------------------------------------------------------------------

func _pickup_ready(dive: TurnResolver) -> bool:
	var tile := dive.current_tile()
	if tile == null or not tile.is_mystery() or tile.highest_dots() != PICKUP_DOTS:
		return false
	return dive.conveyor.slots.size() >= SALVAGE_SLOT and dive.conveyor.slots[SALVAGE_SLOT - 1] == ConveyorState.ID_SALVAGE


func _low_air(dive: TurnResolver) -> bool:
	return dive.o2 <= LOW_AIR_O2 and dive.carried.size() >= 1 and not dive.is_over()


func _advance() -> void:
	if _queue.is_empty():
		changed.emit()
	else:
		_present(_queue.pop_front())


func _present(step: int) -> void:
	_shown[step] = true
	_current = _build(step)
	changed.emit()


func _finish() -> void:
	_active = false
	_current = null
	_queue.clear()
	if progress != null:
		progress.mark_completed()
	changed.emit()


func _build(step: int) -> Prompt:
	var dive := session.resolver()
	var built := Prompt.new()
	built.step = step
	built.text = TEXT[step]
	match step:
		Step.BELT:
			built.slot = dive.conveyor.slots.find(ConveyorState.ID_PROPELLERS) + 1
			built.dim = true
			built.expected_slot = built.slot
			built.expected_row = mini(dive.depth + PropellersCard.budget(dive, built.slot), dive.trench.length())
		Step.SLIDE:
			for slot in range(2, dive.conveyor.slots.size() + 1):
				built.pulse_slots.append(slot)
		Step.PICKUP:
			built.slot = SALVAGE_SLOT
			built.o2 = true
			built.dim = true
			built.expected_slot = SALVAGE_SLOT
		Step.LOW_AIR:
			built.submarine = true
		Step.COLLAPSE:
			built.trench = true
	return built
