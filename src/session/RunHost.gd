extends Node

## Autoload Run. Owns one GameSession. Public methods match the screen intent
## signals. Signals and view_models() carry presenter types only.
## This script has no class_name. The session is created when a caller asks,
## not from _ready, so tests that never use the autoload pay nothing.

signal state_changed
signal screen_requested(screen: StringName, args: Dictionary)
signal turn_resolved(view: TurnView)
signal refused(reason: String)
signal save_failed(message: String)

var _session: GameSession
var _save_dir: String = ""
var _refusal: String = ""
var _preview: int = 0
var _pack: int = -1
var _picks: int = 0
var _progress: TutorialProgress


func use_save_dir(directory: String) -> void:
	_save_dir = directory
	if _session != null:
		_session.use_save_dir(directory)


func start_seed(seed_value: int) -> void:
	var session := GameSession.new()
	_open(session, true)
	session.start_stratum_run(seed_value)


func set_tutorial(progress: TutorialProgress) -> void:
	_progress = progress


func start_lesson(lesson: int) -> void:
	var session := GameSession.new(0, _progress)
	_open(session, false)
	session.start_tutorial(lesson)


func show_title() -> void:
	_request(RunFlow.SCREEN_TITLE, {})


func seed_value() -> int:
	if _session == null:
		return 0
	return _session.seed_value


## The live session, for the dev demo driver.
func demo_session() -> GameSession:
	return _session


func attach_screen(view: Node) -> void:
	if _session != null and view.has_method("bind"):
		view.bind(_session)


func view_models() -> RunViews:
	var views := RunViews.new()
	views.title = _title_model()
	views.dive = DiveModel.new()
	views.dive.hud = HudModel.new()
	views.dive.ledger = LedgerModel.new()
	views.dive.refusal = _refusal
	views.bench = BenchModel.new()
	views.stratum_result = StratumResultModel.new()
	views.run_end = RunEndModel.new()
	views.pause = PauseModel.new()
	if _session == null:
		views.pause.info_line = "Paused"
		return views
	views.dive.hud = HudModel.from(_session)
	if _session.has_bench():
		views.bench = BenchModel.from(_session)
	views.stratum_result = _result_model()
	views.run_end = _run_end_model()
	views.pause.info_line = _pause_line()
	return views


func new_run_pressed(seed_text: String) -> void:
	var seed := randi_range(1, 999983)
	if seed_text.is_valid_int():
		seed = int(seed_text)
	start_seed(seed)


func continue_pressed() -> void:
	if not _has_run():
		return
	var session := GameSession.new()
	_open(session, false)
	if _save_dir == "":
		_request(RunFlow.SCREEN_TITLE, {})
		return
	session.use_save_dir(_save_dir, false)
	if not session.load_run():
		_request(RunFlow.SCREEN_TITLE, {})


func codex_pressed() -> void:
	_request(RunFlow.SCREEN_CODEX, {})


func training_pressed() -> void:
	start_lesson(1)


func settings_pressed() -> void:
	_request(RunFlow.SCREEN_SETTINGS, {})


func quit_pressed() -> void:
	var tree := get_tree()
	if tree != null:
		tree.quit()


func pause_requested() -> void:
	_request(RunFlow.SCREEN_PAUSE, {})


func resume_pressed() -> void:
	_request(RunFlow.SCREEN_DIVE, {})


func quit_confirmed() -> void:
	if _session != null:
		_session.quit_dive()
	_request(RunFlow.SCREEN_TITLE, {})


func back_pressed() -> void:
	_request(RunFlow.SCREEN_TITLE, {})


func card_selected(slot: int) -> void:
	if _session == null:
		return
	var index := slot + 1
	if _session.is_tutorial and not _session.tutorial.permits_slot(index):
		return
	_after(_session.tap_card(index))


func tile_chosen(depth: int, lane: int) -> void:
	if _session == null:
		return
	if _session.is_tutorial and not _session.tutorial.permits_row(depth):
		return
	TapRouter.trench_tap(_session, depth, lane)
	state_changed.emit()


func preview_moved(step: int) -> void:
	if _session == null:
		return
	var destinations := _session.planner.destinations()
	if destinations.is_empty():
		return
	_preview = clampi(_preview + step, 0, destinations.size() - 1)
	_session.planner.focus_destination(destinations[_preview])
	state_changed.emit()


func confirm_pressed() -> void:
	if _session == null:
		return
	_after(_session.confirm())


func cancel_pressed() -> void:
	if _session == null:
		return
	_session.planner.clear()
	_refusal = ""
	state_changed.emit()


func flush_pressed() -> void:
	if _session == null:
		return
	flush_at(_session.planner.slot)


func flush_at(slot: int) -> void:
	if _session == null:
		return
	if _session.is_tutorial and not _session.tutorial.permits_flush():
		return
	if slot < 1:
		_refuse("Select a card")
		return
	_after(_session.tap_flush(slot))


func power_cell_added() -> void:
	if _session == null:
		return
	if _session.is_tutorial and not _session.tutorial.permits_tray():
		return
	var spend := _session.planner.power_cells + 1
	TapRouter.tray_tap(_session, TapRouter.BTN_POWER_CELL, spend)
	state_changed.emit()


func mode_pressed() -> void:
	if _session == null:
		return
	TapRouter.tray_tap(_session, TapRouter.BTN_MODE, 0)
	state_changed.emit()


func tool_chosen(index: int) -> void:
	if _session == null:
		return
	if _session.is_tutorial and not _session.tutorial.permits_tray():
		return
	var tools := _session.run.state.hand.tools
	if index < 0 or index >= tools.size():
		_refuse("No tools")
		return
	TapRouter.tray_tap(_session, TapRouter.BTN_GADGET, index)
	state_changed.emit()


func backpack_cycled() -> void:
	if _session == null:
		return
	var bubbles := HudModel.from(_session).bubbles
	if bubbles.is_empty():
		_refuse("Empty backpack")
		return
	_pack = (_pack + 1) % bubbles.size()
	TapRouter.loot_tap(_session, _pack)
	state_changed.emit()


func coach_skipped() -> void:
	if _session != null:
		_session.tutorial.skip()
	_request(RunFlow.SCREEN_TITLE, {})


func coach_dismissed() -> void:
	if _session != null:
		_session.tutorial.dismiss()
	state_changed.emit()


func archive_all_pressed() -> void:
	if _session == null:
		return
	_session.bank_undecided()
	state_changed.emit()


func archive_pressed(row: int) -> void:
	if _session == null:
		return
	_session.bank_relic(row)
	state_changed.emit()


func scrap_pressed(row: int) -> void:
	if _session == null:
		return
	_session.melt_relic(row)
	state_changed.emit()


func tray_pick(row: int, option: int) -> void:
	if _session == null:
		return
	_session.pick_melt(row, option)
	state_changed.emit()


func bench_confirm_pressed() -> void:
	if _session == null:
		return
	if not _session.confirm_workbench():
		state_changed.emit()


func result_action() -> void:
	if _session == null:
		_request(RunFlow.SCREEN_TITLE, {})
		return
	var lost := _session.run.phase == RunLoop.Phase.LOST
	var over := _session.run.run_over
	_bank(_session.won())
	if lost or over:
		_request(RunFlow.SCREEN_RUN_END, {})
		return
	_session.new_run()


func run_end_done() -> void:
	_request(RunFlow.SCREEN_TITLE, {})


func _open(session: GameSession, save: bool) -> void:
	if _session != null and _session.screen_changed.is_connected(_on_screen):
		_session.screen_changed.disconnect(_on_screen)
	_session = session
	_refusal = ""
	_preview = 0
	_pack = -1
	if save and _save_dir != "":
		_session.use_save_dir(_save_dir)
	_session.screen_changed.connect(_on_screen)


func _on_screen(screen: int) -> void:
	match screen:
		RunSession.SCREEN_WORKBENCH:
			_request(RunFlow.SCREEN_BENCH, {})
		RunSession.SCREEN_RESULT:
			_request(RunFlow.SCREEN_STRATUM_RESULT, {})
		RunSession.SCREEN_INTERMISSION:
			if _session != null and _session.continue_from_intermission():
				return
			_request(RunFlow.SCREEN_STRATUM_RESULT, {})
		_:
			_request(RunFlow.SCREEN_DIVE, {})


func _after(report: TurnReport) -> void:
	if report != null and not report.legal:
		_refusal = report.reason
		refused.emit(report.reason)
	elif report != null:
		_refusal = ""
		_preview = 0
	state_changed.emit()


func _refuse(reason: String) -> void:
	_refusal = reason
	refused.emit(reason)
	state_changed.emit()


func _request(screen: StringName, args: Dictionary) -> void:
	screen_requested.emit(screen, args)
	state_changed.emit()


func _title_model() -> TitleModel:
	var model := TitleModel.new()
	model.continue_enabled = _has_run()
	model.status_line = "Run saved" if model.continue_enabled else "No run saved"
	model.quit_visible = true
	return model


func _has_run() -> bool:
	if _save_dir == "":
		return false
	var store := SaveStore.new(_save_dir)
	if not store.exists("run"):
		return false
	var loaded := store.read_document("run")
	if not loaded["ok"]:
		return false
	return int(loaded["data"].get("training_lesson", 0)) <= 0


func _pause_line() -> String:
	if _session == null:
		return "Paused"
	var hud := HudModel.from(_session)
	if hud.stratum_name.is_empty():
		return "Dive %d" % hud.dive
	return "%s  dive %d" % [hud.stratum_name, hud.dive]


func _result_model() -> StratumResultModel:
	var model := StratumResultModel.new()
	if _session == null:
		return model
	var hud := HudModel.from(_session)
	if _session.run.phase == RunLoop.Phase.LOST:
		model.headline = "Stratum lost"
		model.action_text = "Run End"
	elif _session.won():
		model.headline = "Quota met"
		model.action_text = "Run End" if _session.run.run_over else "Next stratum"
	else:
		model.headline = "Dive over"
		model.action_text = "Continue"
	model.points_line = hud.score_label()
	model.next_name = hud.stratum_name
	return model


func _run_end_model() -> RunEndModel:
	var model := RunEndModel.new()
	if _session == null:
		model.headline = "Run over"
		model.picks_unspent = _picks
		return model
	model.seed_text = "Seed %d" % _session.seed_value
	model.won = _session.won()
	model.headline = "Vault cleared" if model.won else "Run over"
	model.picks_unspent = _picks
	return model


func _bank(cleared: bool) -> void:
	if _session == null or _save_dir == "" or _session.run.state.training:
		return
	var store := SaveStore.new(_save_dir)
	var loaded := ProfileSave.load(store)
	if not loaded["ok"]:
		return
	var profile: ProfileData = loaded["profile"]
	profile.absorb_run(_session.run.state, cleared)
	_picks = profile.archive_picks_unspent
	ProfileSave.save(store, profile)
