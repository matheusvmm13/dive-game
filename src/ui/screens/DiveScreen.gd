extends Control

signal card_selected(slot: int)
signal tile_chosen(depth: int, lane: int)
signal preview_moved(step: int)
signal confirm_pressed
signal cancel_pressed
signal flush_pressed
signal flush_at(slot: int)
signal power_cell_added
signal tool_chosen(index: int)
signal backpack_cycled
signal pause_requested
signal blackout_continue_pressed
signal coach_dismissed
signal coach_skipped

var _session: GameSession
var _tool_mode: bool = false
var _tool_index: int = 0


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	$PlayColumn.row_tapped.connect(func(row: int, column: int) -> void: tile_chosen.emit(row, column))
	$PlayColumn.tile_hovered.connect(func(view: TileView, rect: Rect2) -> void:
		$TooltipPanel.show_tip(view.title, view.body, rect, view.relic_sprite))
	$PlayColumn.tile_unhovered.connect(func() -> void: $TooltipPanel.hide_tip())
	$ConveyorStrip.card_tapped.connect(func(slot: int) -> void: card_selected.emit(slot - 1))
	$ConveyorStrip.flush_tapped.connect(func(slot: int) -> void: flush_at.emit(slot))
	$ConveyorStrip.confirm_tapped.connect(func() -> void: confirm_pressed.emit())
	$ConveyorStrip.cancel_tapped.connect(func() -> void: cancel_pressed.emit())
	$ConveyorStrip.tip_shown.connect(func(heading: String, text: String, rect: Rect2) -> void:
		$TooltipPanel.show_tip(heading, text, rect, null, true))
	$ConveyorStrip.tip_hidden.connect(func() -> void: $TooltipPanel.hide_tip())
	$ConveyorStrip.card_arrived.connect(func() -> void: $PlayColumn.burst_at_diver())
	$SideMeters.loot_tapped.connect(func(_index: int) -> void: backpack_cycled.emit())
	$SideMeters.power_cell_tapped.connect(func(_spend: int) -> void: power_cell_added.emit())
	$SideMeters.tool_tapped.connect(func(index: int) -> void: tool_chosen.emit(index))
	$CoachOverlay.dismiss_pressed.connect(func() -> void: coach_dismissed.emit())
	$CoachOverlay.skip_pressed.connect(func() -> void: coach_skipped.emit())
	grab_focus()


func _exit_tree() -> void:
	_unbind()


func bind(session: GameSession) -> void:
	_unbind()
	_session = session
	$PlayColumn.bind(session)
	$SideMeters.bind(session)
	$ConveyorStrip.bind(session)
	_session.turn_resolved.connect(_on_turn)
	_session.planner.changed.connect(_refresh_columns)
	_session.tutorial.changed.connect(_refresh_columns)
	_refresh_columns()


func show_state(model: DiveModel) -> void:
	if model == null or model.hud == null:
		return
	$Left/LedgerGauge.text = model.hud.score_label()
	$Left/StratumLabel.text = model.hud.stratum_line() if model.hud.stratum_line() != "" else model.hud.dive_label()
	$Left/DepthTrack.text = model.hud.depth_label()
	$Right/O2Gauge.text = model.hud.o2_label()
	if not _tool_mode:
		$RefusalLabel.text = model.refusal
	_refresh_columns()


func play_turn(_view: TurnView) -> void:
	_refresh_columns()


func show_coach(prompt: String) -> void:
	$CoachOverlay.visible = prompt != ""


func _unhandled_input(event: InputEvent) -> void:
	if _tool_mode and event.is_action_pressed(&"ui_left"):
		_tool_index = maxi(_tool_index - 1, 0)
		_show_tools()
	elif _tool_mode and event.is_action_pressed(&"ui_right"):
		_tool_index += 1
		_show_tools()
	elif event.is_action_pressed(&"slot_1"):
		_emit_card(0)
	elif event.is_action_pressed(&"slot_2"):
		_emit_card(1)
	elif event.is_action_pressed(&"slot_3"):
		_emit_card(2)
	elif event.is_action_pressed(&"slot_4"):
		_emit_card(3)
	elif event.is_action_pressed(&"slot_5"):
		_emit_card(4)
	elif event.is_action_pressed(&"preview_up"):
		preview_moved.emit(-1)
	elif event.is_action_pressed(&"preview_down"):
		preview_moved.emit(1)
	elif event.is_action_pressed(&"confirm"):
		if _tool_mode:
			_tool_mode = false
			tool_chosen.emit(_tool_index)
		else:
			confirm_pressed.emit()
	elif event.is_action_pressed(&"cancel"):
		if _tool_mode:
			_tool_mode = false
			$RefusalLabel.text = ""
		elif _session != null and _session.planner.has_selection():
			cancel_pressed.emit()
		else:
			pause_requested.emit()
	elif event.is_action_pressed(&"flush"):
		flush_pressed.emit()
	elif event.is_action_pressed(&"add_power_cell"):
		power_cell_added.emit()
	elif event.is_action_pressed(&"tools"):
		_enter_tools()
	elif event.is_action_pressed(&"cycle_backpack"):
		backpack_cycled.emit()
	elif event.is_action_pressed(&"pause"):
		pause_requested.emit()
	else:
		return
	get_viewport().set_input_as_handled()


func _emit_card(slot: int) -> void:
	_tool_mode = false
	card_selected.emit(slot)


func _enter_tools() -> void:
	var count := 0
	if _session != null:
		count = _session.run.state.hand.tools.size()
	if count == 0:
		tool_chosen.emit(-1)
		return
	_tool_mode = true
	_tool_index = mini(_tool_index, count - 1)
	_show_tools()


func _show_tools() -> void:
	var count := 0
	if _session != null:
		count = _session.run.state.hand.tools.size()
	if count == 0:
		_tool_mode = false
		return
	_tool_index = clampi(_tool_index, 0, count - 1)
	$RefusalLabel.text = "Tools %d/%d" % [_tool_index + 1, count]


func _on_turn(report: TurnReport, cues: Array[int]) -> void:
	var played := _session.planner.last_action if _session != null else null
	if report != null and report.legal:
		$PlayColumn.animate_diver_to_current(report, cues)
	_refresh_columns()
	if report != null and report.legal and played != null and played.tool_id == "":
		$ConveyorStrip.play_turn(played.slot, $PlayColumn.get_diver_global_center(), played.kind == TurnAction.Kind.FLUSH)
	if cues.has(FeedbackCues.SCAN):
		$PlayColumn.play_scan()
	if report != null and _session != null:
		$SideMeters.show_turn(report, _session.planner.last_o2_before, _session.planner.last_relics_before)


func _refresh_columns() -> void:
	if _session == null:
		return
	$PlayColumn.refresh()
	$SideMeters.refresh()
	$ConveyorStrip.refresh()
	$ChipStrip.refresh(_session)
	var over := _session.screen == RunSession.SCREEN_DIVING and _session.resolver().is_over()
	$BlackoutPanel.visible = over
	var prompt := _session.tutorial.prompt()
	if prompt == null:
		$CoachOverlay.show_prompt(null, [] as Array[Rect2], [] as Array[Rect2])
		return
	var holes: Array[Rect2] = []
	var pulses: Array[Rect2] = []
	if prompt.slot > 0:
		holes.append($ConveyorStrip.get_slot_global_rect(prompt.slot))
	if prompt.expected_row >= 0:
		holes.append($PlayColumn.get_row_global_rect(prompt.expected_row))
	$CoachOverlay.show_prompt(prompt, holes, pulses)


func _unbind() -> void:
	if _session == null:
		return
	if _session.turn_resolved.is_connected(_on_turn):
		_session.turn_resolved.disconnect(_on_turn)
	if _session.planner != null and _session.planner.changed.is_connected(_refresh_columns):
		_session.planner.changed.disconnect(_refresh_columns)
	if _session.tutorial != null and _session.tutorial.changed.is_connected(_refresh_columns):
		_session.tutorial.changed.disconnect(_refresh_columns)
	_session = null

