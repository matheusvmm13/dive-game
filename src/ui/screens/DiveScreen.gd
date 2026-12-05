extends Control

signal card_selected(slot: int)
signal tile_chosen(depth: int, lane: int)
signal preview_moved(step: int)
signal confirm_pressed
signal cancel_pressed
signal flush_pressed
signal flush_at(slot: int)
signal power_cell_added
signal mode_pressed
signal tool_chosen(index: int)
signal backpack_cycled
signal pause_requested
signal events_played(events: Array[StringName])
signal coach_dismissed
signal coach_skipped

var _session: GameSession
var _tool_mode: bool = false
var _tool_index: int = 0
var _blackout_open: bool = false
var _fade_tween: Tween = null


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	$PlayColumn.row_tapped.connect(func(row: int, column: int) -> void: tile_chosen.emit(row, column))
	$PlayColumn.tile_hovered.connect(func(view: TileView, rect: Rect2) -> void:
		$TooltipPanel.show_tip(view.title, view.body, rect, view.relic_sprite))
	$PlayColumn.tile_unhovered.connect(func() -> void: $TooltipPanel.hide_tip())
	$ConveyorStrip.card_tapped.connect(func(slot: int) -> void: card_selected.emit(slot - 1))
	$ConveyorStrip.flush_tapped.connect(func(slot: int) -> void: flush_at.emit(slot))
	$ConveyorStrip.mode_tapped.connect(func() -> void: mode_pressed.emit())
	$ConveyorStrip.confirm_tapped.connect(func() -> void: confirm_pressed.emit())
	$ConveyorStrip.cancel_tapped.connect(func() -> void: cancel_pressed.emit())
	$ConveyorStrip.tip_shown.connect(func(heading: String, text: String, rect: Rect2) -> void:
		$TooltipPanel.show_tip(heading, text, rect, null, true))
	$ConveyorStrip.tip_hidden.connect(func() -> void: $TooltipPanel.hide_tip())
	$ConveyorStrip.card_arrived.connect(func() -> void: $PlayColumn.burst_at_diver())
	$SideMeters.tip_shown.connect(func(heading: String, text: String, rect: Rect2) -> void:
		$TooltipPanel.show_tip(heading, text, rect))
	$SideMeters.tip_hidden.connect(func() -> void: $TooltipPanel.hide_tip())
	$SideMeters.loot_tapped.connect(func(_index: int) -> void: backpack_cycled.emit())
	$SideMeters.power_cell_tapped.connect(func(_spend: int) -> void: power_cell_added.emit())
	$SideMeters.tool_tapped.connect(func(index: int) -> void: tool_chosen.emit(index))
	$BlackoutPanel.continue_pressed.connect(_close_blackout)
	$LegendPanel.closed.connect(grab_focus)
	$SideMeters.legend_tapped.connect($LegendPanel.open)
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
	_open_blackout_if_fresh()
	_refresh_columns()


func show_state(model: DiveModel) -> void:
	if model == null or model.hud == null:
		return
	if not _tool_mode:
		$RefusalLabel.text = model.refusal
	_refresh_columns()


func play_turn(_view: TurnView) -> void:
	_refresh_columns()


func show_coach(prompt: String) -> void:
	$CoachOverlay.visible = prompt != ""


## The session starts the next dive at once after a blackout, so the panel opens over the fresh
## dive and holds the input until CONTINUE.
func _open_blackout_if_fresh() -> void:
	var summary := _session.last_dive
	var dive := _session.resolver()
	if summary == null or summary.outcome != TurnResolver.OUTCOME_BLACKOUT or dive.is_over():
		return
	if dive.turn_number != 0:
		return
	_blackout_open = true
	$BlackoutPanel.show_summary(summary.relics_lost, summary.points_lost, LedgerModel.for_level(_session))


func _stop_fade() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = null


func _close_blackout() -> void:
	_blackout_open = false
	_stop_fade()
	$Fade.modulate.a = 0.0
	$BlackoutPanel.visible = false
	grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if _blackout_open:
		get_viewport().set_input_as_handled()
		return
	if $LegendPanel.visible:
		if event.is_action_pressed(&"legend") or event.is_action_pressed(&"cancel") or event.is_action_pressed(&"pause"):
			$LegendPanel.close()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"legend"):
		$LegendPanel.open()
		get_viewport().set_input_as_handled()
		return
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
	var move := {}
	var cells_before: int = _session.planner.last_power_cells_before if _session != null else 0
	if report != null and report.legal:
		move = $PlayColumn.animate_diver_to_current(report, cues)
	_refresh_columns()
	if report != null and report.legal and played != null and played.tool_id == "":
		$ConveyorStrip.play_turn(played.slot, $PlayColumn.get_diver_global_center(), played.kind == TurnAction.Kind.FLUSH)
	if report != null and report.legal:
		_play_juice(report, cues, played, move, cells_before)
	if cues.has(FeedbackCues.SCAN):
		$PlayColumn.play_scan()
	if report != null and _session != null:
		$SideMeters.show_turn(report, _session.planner.last_o2_before, _session.planner.last_relics_before)


## Plays the juice rows of ART_BIBLE 12 that belong to a resolved turn. The card, belt and flush
## rows are the `ConveyorStrip` animation; the hop, land and states are the `PlayColumn` tween.
## Here: the sparks, the extra bubbles, the fade, and the effects that wait for the landing.
func _play_juice(report: TurnReport, cues: Array[int], played: TurnAction, move: Dictionary, cells_before: int) -> void:
	var events := JuiceTable.events_for(report, cues, played, int(move.get("rows", 0)), move.get("landed_on", &""), cells_before)
	events_played.emit(events)
	var land_in := float(move.get("land_in", 0.0)) if MotionSetting.enabled else 0.0
	var diver: Vector2 = $PlayColumn.get_diver_global_center()
	var rack: Vector2 = $SideMeters.get_rack_global_center()
	for event in events:
		var particles: Dictionary = JuiceTable.row(event).get("particles", {})
		if particles.is_empty() or event == JuiceTable.CARD_PLAY or event == JuiceTable.HOP:
			continue
		var kind: String = particles.get("kind", "")
		var count: int = particles.get("count", 0)
		match event:
			JuiceTable.CELL_GAIN, JuiceTable.CELL_SPEND:
				$SparksRack.burst_at(rack, kind, count)
			JuiceTable.TIER_REVEAL:
				_after(0.55, func() -> void: _burst_reveals(kind, count))
			JuiceTable.LAND, JuiceTable.CORAL_SMASH, JuiceTable.VENT_HISS, JuiceTable.TOXIC_HISS, JuiceTable.CASE_OPEN, JuiceTable.RELIC_PICKUP:
				_after(land_in, func() -> void: _burst_diver(kind, count))
			JuiceTable.LOW_O2, JuiceTable.BLACKOUT, JuiceTable.SURFACE, JuiceTable.TOOL_PLAY, JuiceTable.FLUSH:
				_after(land_in, func() -> void: _burst_diver(kind, count))
			_:
				_burst_diver(kind, count)
	if events.has(JuiceTable.BLACKOUT) and MotionSetting.enabled:
		_stop_fade()
		_fade_tween = create_tween()
		_fade_tween.tween_interval(land_in + 0.3)
		_fade_tween.tween_property($Fade, "modulate:a", 0.75, 1.0)


func _burst_diver(kind: String, count: int) -> void:
	if kind == "bubbles":
		$PlayColumn.burst_at_diver(clampi(ceili(count / 4.0), 1, 4))
	else:
		$SparksDiver.burst_at($PlayColumn.get_diver_global_center() + Vector2(0, -12), kind, count)


func _burst_reveals(kind: String, count: int) -> void:
	for key in $PlayColumn.fresh_reveal_keys():
		$SparksTile.burst_at($PlayColumn.get_tile_global_center(key.x, key.y), kind, count)
		return


func _after(seconds: float, action: Callable) -> void:
	if seconds <= 0.0:
		action.call()
		return
	get_tree().create_timer(seconds).timeout.connect(action)


func _refresh_columns() -> void:
	if _session == null:
		return
	if not _session.resolver().is_over() and not _blackout_open:
		_stop_fade()
		$Fade.modulate.a = 0.0
	var dive := _session.resolver()
	$TunnelVision.set_air(dive.o2, dive.max_o2(), dive.next_turn_drain())
	$LightShafts.set_depth(dive.depth, _session.run.trench.length())
	$PlayColumn.refresh()
	$SideMeters.refresh()
	$ConveyorStrip.refresh()
	$ChipStrip.refresh(_session)
	_show_coach_prompt()
	_show_coach_prompt_after_layout()


## The spotlight rects come from nodes that lay out after a refresh, so the prompt is
## placed again one frame later.
func _show_coach_prompt_after_layout() -> void:
	if _session == null or _session.tutorial.prompt() == null or not is_inside_tree():
		return
	await get_tree().process_frame
	if _session != null and is_inside_tree():
		_show_coach_prompt()


func _show_coach_prompt() -> void:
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
	_stop_fade()
	if _session == null:
		return
	if _session.turn_resolved.is_connected(_on_turn):
		_session.turn_resolved.disconnect(_on_turn)
	if _session.planner != null and _session.planner.changed.is_connected(_refresh_columns):
		_session.planner.changed.disconnect(_refresh_columns)
	if _session.tutorial != null and _session.tutorial.changed.is_connected(_refresh_columns):
		_session.tutorial.changed.disconnect(_refresh_columns)
	_session = null

