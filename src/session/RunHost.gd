extends Node

## Autoload Run. Owns one RunSession. Public methods match the screen intent
## signals. Signals and view_models() carry presenter types only.
## This script has no class_name. The session is created when a caller asks,
## not from _ready, so tests that never use the autoload pay nothing.

signal state_changed
signal screen_requested(screen: StringName, args: Dictionary)
signal turn_resolved(view: TurnView)
signal refused(reason: String)
signal save_failed(message: String)

var _session: RunSession


func start_seed(seed_value: int) -> void:
	_session = GameSession.new()
	_session.start_stratum_run(seed_value)
	_request(RunFlow.SCREEN_DIVE, {"seed": seed_value})


func start_lesson(lesson: int) -> void:
	_session = GameSession.new()
	_session.start_tutorial(lesson)
	_request(RunFlow.SCREEN_DIVE, {"lesson": lesson})


func seed_value() -> int:
	if _session == null:
		return 0
	return _session.seed_value


func view_models() -> RunViews:
	var views := RunViews.new()
	views.title = TitleModel.new()
	views.dive = DiveModel.new()
	views.dive.hud = HudModel.new()
	views.dive.ledger = LedgerModel.new()
	views.bench = BenchModel.new()
	views.stratum_result = StratumResultModel.new()
	views.run_end = RunEndModel.new()
	views.pause = PauseModel.new()
	return views


func new_run_pressed(seed_text: String) -> void:
	_request(RunFlow.SCREEN_DIVE, {"seed_text": seed_text})


func continue_pressed() -> void:
	_request(RunFlow.SCREEN_DIVE, {})


func codex_pressed() -> void:
	_request(RunFlow.SCREEN_CODEX, {})


func training_pressed() -> void:
	_request(RunFlow.SCREEN_DIVE, {"training": true})


func settings_pressed() -> void:
	_request(RunFlow.SCREEN_SETTINGS, {})


func quit_pressed() -> void:
	_request(RunFlow.SCREEN_TITLE, {})


func pause_requested() -> void:
	_request(RunFlow.SCREEN_PAUSE, {})


func resume_pressed() -> void:
	_request(RunFlow.SCREEN_DIVE, {})


func quit_confirmed() -> void:
	_request(RunFlow.SCREEN_TITLE, {})


func back_pressed() -> void:
	_request(RunFlow.SCREEN_TITLE, {})


func _request(screen: StringName, args: Dictionary) -> void:
	screen_requested.emit(screen, args)
	state_changed.emit()
