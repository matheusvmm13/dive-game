class_name TutorialCoach
extends RefCounted

## The first-level tutorial as a small state machine: which prompt is showing, what
## it spotlights and whether it restricts input. It only reads the session and is
## told about turns and screen changes, so it is testable without a scene; the
## overlay just draws `prompt()`.
##
## Lessons, each shown at most once for the whole campaign:
##   level 1: the belt (Propellers, Slot 3), the slide, the pickup (Salvage, with the
##            oxygen cost of relics), low air, the between-dive collapse, and the
##            Salvage Press (Archive scores a relic, Scrap trades it for a tool)
##   level 2: Sonar clicks onto Slot 4
##   level 3: the first two-lane fork
##   any:     the first tool gained (spotlight the tool tray)
## Level 4 teaches with hazard tooltips instead (see HazardTooltips).
## The belt, pickup and Sonar steps wait for the spotlighted action; the others only
## teach. Tapping a prompt dismisses it; SKIP ends the tutorial for good.

signal changed

enum Step { NONE, BELT, SLIDE, PICKUP, LOW_AIR, COLLAPSE, SONAR, FORK, GADGET, WORKBENCH }

## The line under a locked step: what to tap. Every step that locks taps (`expected_slot`) has one.
const HINTS := {
	Step.BELT: "Tap Propellers (3), then Row 3 twice.",
	Step.PICKUP: "Tap Salvage (3) twice to grab the relic.",
	Step.SONAR: "Tap Sonar, then the lit tile.",
}

const TEXT := {
	Step.BELT: "Slot position = Action Power. Tap Propellers (3) to dive 3 tiles down.",
	Step.SLIDE: "Used cards reset to Slot 1. Unused cards slide right and grow stronger.",
	Step.PICKUP: "Tap Salvage to grab the relic. Relics hide their tier until you lift them. Each relic drains 1 extra O2 per turn and slows you down!",
	Step.LOW_AIR: "Air is getting low! Head back to the submarine before hitting 0 O2, or you'll drop everything.",
	Step.COLLAPSE: "Empty tiles vanish between dives, pulling deeper relics closer to the surface.",
	Step.SONAR: "Sonar reveals the tier and the point value of hidden relics ahead.",
	Step.FORK: "The trench splits! Choose the safe fast lane or the risky relic lane.",
	Step.GADGET: "Tools are free single-use items. Play one per turn without shifting your belt.",
	Step.WORKBENCH: "ARCHIVE scores a relic toward the quota. SCRAP trades it for a new tool.",
}

## Which lessons each scripted level can teach (the tool lesson is open to all).
const LESSONS := {
	1: [Step.BELT, Step.SLIDE, Step.PICKUP, Step.LOW_AIR, Step.COLLAPSE, Step.WORKBENCH],
	2: [Step.SONAR],
	3: [Step.FORK],
	4: [],
}
const HAZARD_LEVEL := 4
const SONAR_SLOT := 4
const SONAR_TARGET_DOTS := 2

## Half of the 25 starting oxygen.
const LOW_AIR_O2 := RunState.BASE_MAX_O2 / 2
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
	## Trench row to spotlight (the 2-dot tile Sonar points at), or 0.
	var tile_row: int = 0
	## First row and row count of a fork whose two lanes pulse, or (0, 0).
	var fork_rows: Vector2i = Vector2i.ZERO
	## Spotlight the tool tray.
	var tray: bool = false
	## Dim the rest of the screen around the spotlight.
	var dim: bool = false
	## While set, only this slot (and `expected_row`) accept taps.
	var expected_slot: int = 0
	var expected_row: int = -1
	## What to tap while the step is locked (empty when it is not).
	var hint: String = ""


var session: GameSession
var progress: TutorialProgress

var _active: bool = false
var _current: Prompt = null
var _queue: Array[int] = []
var _shown: Dictionary = {}
var _collapse: CollapsePlan = null
## A tool was gained while another prompt was up; teach it next.
var _tool_pending: bool = false

## The player skipped: this campaign is over and later levels are normal ones.
var skipped: bool = false


func _init(game: GameSession, store: TutorialProgress = null) -> void:
	session = game
	progress = store


# --- reading ---------------------------------------------------------------------

func is_active() -> bool:
	return _active


func prompt() -> Prompt:
	return _current


## Hazard tooltips belong to the hazards lesson only.
func tooltips_enabled() -> bool:
	return _active and session.tutorial_level == HAZARD_LEVEL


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

## A level (tutorial or not) just started. Lessons already taught stay taught for
## the rest of the campaign; the first lesson starts it afresh.
func begin_level() -> void:
	_current = null
	_queue.clear()
	_collapse = null
	_active = session.is_tutorial
	skipped = false
	if session.tutorial_level <= 1:
		_shown.clear()
		_tool_pending = false
	if _active:
		_queue_opening_lessons()
		_advance()
	else:
		changed.emit()


func dismiss() -> void:
	if _current == null:
		return
	_current = null
	_advance()


func skip() -> void:
	if _active:
		skipped = true
		_finish()


## The first tool landed in the hand (a reward pick or a Salvage draw).
func on_tool_gained() -> void:
	if not _active or _shown.has(Step.GADGET):
		return
	if _current != null or session.screen != GameSession.SCREEN_DIVING:
		_tool_pending = true
	else:
		_present(Step.GADGET)


## A committed turn. Prompts that no longer apply are dropped, then the lessons
## this turn unlocked are queued in order.
func on_turn(report: TurnReport) -> void:
	if not _active or not report.legal or session.screen != GameSession.SCREEN_DIVING:
		return
	_current = null
	_queue.clear()
	var dive := session.resolver()
	if _teaches(Step.SLIDE) and _shown.has(Step.BELT) and not _shown.has(Step.SLIDE):
		_queue.append(Step.SLIDE)
	if _teaches(Step.PICKUP) and not _shown.has(Step.PICKUP) and _pickup_ready(dive):
		_queue.append(Step.PICKUP)
	if _teaches(Step.LOW_AIR) and not _shown.has(Step.LOW_AIR) and _low_air(dive):
		_queue.append(Step.LOW_AIR)
	if _fork_ready(dive):
		_queue.append(Step.FORK)
	_advance()


func on_screen(screen: int) -> void:
	if not _active:
		return
	match screen:
		GameSession.SCREEN_DIVING:
			_on_dive_screen()
		GameSession.SCREEN_WORKBENCH:
			_current = null
			_queue.clear()
			if _teaches(Step.WORKBENCH) and not _shown.has(Step.WORKBENCH):
				_present(Step.WORKBENCH)
			else:
				changed.emit()
		GameSession.SCREEN_INTERMISSION, GameSession.SCREEN_RESULT:
			_current = null
			_queue.clear()
			changed.emit()


# --- internals ------------------------------------------------------------------------

func _teaches(step: int) -> bool:
	return LESSONS.get(session.tutorial_level, []).has(step)


func _queue_opening_lessons() -> void:
	match session.tutorial_level:
		1:
			_queue.append(Step.BELT)
		2:
			_queue.append(Step.SONAR)
	if _fork_ready(session.resolver()):
		_queue.append(Step.FORK)


## Entering a dive: the collapse lesson on dive 2 of the first level, or the fork
## lesson when the dive starts right before a split.
func _on_dive_screen() -> void:
	_current = null
	_queue.clear()
	if _teaches(Step.COLLAPSE) and session.run.state.dive_number == COLLAPSE_DIVE \
			and session.run.last_collapse != null and not _shown.has(Step.COLLAPSE):
		_collapse = session.run.last_collapse
		_queue.append(Step.COLLAPSE)
	if _fork_ready(session.resolver()):
		_queue.append(Step.FORK)
	if not _queue.is_empty():
		_advance()
	else:
		changed.emit()


## Standing on the tile right before a fork splits (the submarine, if it splits at
## depth 1).
func _fork_ready(dive: TurnResolver) -> bool:
	if not _teaches(Step.FORK) or _shown.has(Step.FORK) or dive.is_over():
		return false
	for info in dive.trench.forks():
		if info.start - 1 == dive.depth:
			return true
	return false


func _pickup_ready(dive: TurnResolver) -> bool:
	var tile := dive.current_tile()
	if tile == null or not tile.is_mystery() or tile.highest_dots() != PICKUP_DOTS:
		return false
	return dive.conveyor.slots.size() >= SALVAGE_SLOT and dive.conveyor.slots[SALVAGE_SLOT - 1] == ConveyorState.ID_SALVAGE


func _low_air(dive: TurnResolver) -> bool:
	return dive.o2 <= LOW_AIR_O2 and dive.carried.size() >= 1 and not dive.is_over()


func _advance() -> void:
	if not _queue.is_empty():
		_present(_queue.pop_front())
	elif _tool_pending and session.screen == GameSession.SCREEN_DIVING:
		_present(Step.GADGET)
	else:
		changed.emit()


func _present(step: int) -> void:
	_shown[step] = true
	if step == Step.GADGET:
		_tool_pending = false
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
	built.hint = HINTS.get(step, "")
	match step:
		Step.BELT:
			built.slot = dive.conveyor.slots.find(ConveyorState.ID_PROPELLERS) + 1
			built.dim = true
			built.expected_slot = built.slot
			built.expected_row = dive.trench.row_of(mini(dive.depth + PropellersCard.budget(dive, built.slot), dive.trench.length()))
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
		Step.SONAR:
			built.slot = dive.conveyor.slots.find(ConveyorState.ID_SONAR) + 1
			built.tile_row = dive.trench.row_of(_sonar_target(dive))
			built.dim = true
			built.expected_slot = built.slot
		Step.FORK:
			for info in dive.trench.forks():
				if info.start - 1 == dive.depth:
					built.fork_rows = Vector2i(info.start_row, info.rows())
		Step.GADGET:
			built.tray = true
			built.dim = true
	return built


## Depth of the nearest face-down 2-dot tile ahead, or 0.
func _sonar_target(dive: TurnResolver) -> int:
	for entry in dive.trench.tiles_below(dive.depth):
		if entry.tile.is_unrevealed_mystery() and entry.tile.highest_dots() == SONAR_TARGET_DOTS:
			return entry.depth
	return 0
