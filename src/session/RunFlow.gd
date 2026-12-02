class_name RunFlow
extends RefCounted

## The run states of GDD section 3.1. The legacy shell still shows four screens.
## This class picks the state. RunSession keeps the screen signal and the coach.

enum State {
	TITLE,
	TRAINING,
	DIVE,
	SORTING_BENCH,
	STRATUM_RESULT,
	RUN_END,
	CODEX,
	SETTINGS,
	PAUSE,
}

## Same numbers the legacy shell has always used.
const LEGACY_DIVING := 0
const LEGACY_INTERMISSION := 1
const LEGACY_RESULT := 2
const LEGACY_BENCH := 3

var state: State = State.DIVE
var screen: int = LEGACY_DIVING


## A screen the legacy shell asked for. Intermission stays the Dive state:
## GDD section 3.1 has no screen between two dives of one stratum.
func show_legacy(next_screen: int) -> void:
	screen = next_screen
	match next_screen:
		LEGACY_DIVING, LEGACY_INTERMISSION:
			state = State.DIVE
		LEGACY_BENCH:
			state = State.SORTING_BENCH
		LEGACY_RESULT:
			state = State.STRATUM_RESULT
		_:
			state = State.TITLE


## After a dive or a bench confirm. A loss is Run End. A win stays Stratum Result
## until the stratum number can end the run (S2-05).
func apply_phase(phase: int, stratum_index: int = 0) -> void:
	match phase:
		RunLoop.Phase.WORKBENCH:
			show_legacy(LEGACY_BENCH)
		RunLoop.Phase.WON:
			show_legacy(LEGACY_RESULT)
			state = State.RUN_END if stratum_index >= StratumTable.count() else State.STRATUM_RESULT
		RunLoop.Phase.LOST:
			show_legacy(LEGACY_RESULT)
			state = State.RUN_END
		_:
			show_legacy(LEGACY_INTERMISSION)
