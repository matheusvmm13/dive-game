class_name LessonsDriver
extends ShotDriver

## Dev tool: walks through the teaching beats of lessons 2-4 (Sonar, the fork, the
## first gadget, hazard tooltips) with the real session calls and saves a screenshot
## of each. Start with: godot res://src/ui/StageShell.tscn -- --lessons-shots=/some/dir

const REB := ConveyorState.ID_REBREATHER
const SALV := ConveyorState.ID_SALVAGE
const PROPS := ConveyorState.ID_PROPELLERS
const SONAR := ConveyorState.ID_SONAR
const TOW := ConveyorState.ID_TOW


func setup(game: GameSession, shots_dir: String) -> void:
	_prepare(game, shots_dir)
	_play.call_deferred()


func _play() -> void:
	await _lesson_two()
	await _first_gadget()
	await _lesson_three()
	await _lesson_four()
	get_tree().quit()


func _lesson_two() -> void:
	_session.start_tutorial(2)
	await _wait(0.12)
	await _shot("L2-sonar-clicks-onto-slot-4")
	await _wait(0.8)
	await _shot("L2-sonar-spotlight")
	_session.tap_card(4)
	await _settle(3)
	await _shot("L2-sonar-preview")
	_session.tap_card(4)
	await _settle(8)
	await _shot("L2-sonar-revealed")


func _first_gadget() -> void:
	_session.run.state.hand.offer([Gadgets.SPARE_O2_CANISTER] as Array[String], 1)
	await _settle(3)
	await _shot("gadget-offer")
	_session.choose_offer([0] as Array[int])
	await _settle(4)
	await _shot("gadget-tray-spotlight")
	_session.tutorial.dismiss()


func _lesson_three() -> void:
	_session.start_tutorial(3)
	await _settle(6)
	await _shot("L3-fork-both-lanes-pulse")
	_session.tutorial.dismiss()
	_session.planner.tap_card(5)
	await _settle(3)
	await _shot("L3-lane-destinations-preview")
	_session.tap_destination(_destination(2, TrenchLayout.RIGHT))
	await _settle(10)
	await _shot("L3-risky-relic-lane-taken")


func _lesson_four() -> void:
	_session.start_tutorial(4)
	_session.resolver().conveyor.slots = [REB, SALV, SONAR, TOW, PROPS] as Array[String]
	_session.planner.clear()
	_session.planner.tap_card(5)
	await _settle(4)
	await _shot("L4-coral-tooltip")
	_session.planner.clear()
	_session.run.trench.tile_at(3).smash()
	_session.resolver().depth = 4
	_session.planner.tap_card(5)
	await _settle(4)
	await _shot("L4-current-tooltip")
