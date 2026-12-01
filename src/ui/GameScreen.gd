class_name GameScreen
extends Control

## The diving screen. It forwards taps to TapRouter, keeps a little animation
## state (diver position, conveyor slide, flashes, particles) and asks the
## painters to draw. No game rules live here.

const FLOATER_STACK_GAP := 9.0

var session: GameSession

var diver_row: float = 0.0
var _time: float = 0.0
var _destinations: Array[TurnPlanner.Destination] = []
var _hover: TurnPlanner.Destination = null
var _shown_slots: Array[String] = []
var _offsets: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _dim: float = 0.0
var _flash: Color = Color(1, 1, 1, 0)
var _bubbles: Array[Dictionary] = []
var _shake: float = 0.0
var _collapse_plan: CollapsePlan = null
var _collapse_time: float = 0.0
var _animated_plan: CollapsePlan = null
var _floaters: Array[Dictionary] = []
var _snap_age: float = 0.0
var _snap_serial: int = 0
var _hurt_left: float = 0.0
## One-shot pack FX (bubbles, puffs): name, centre, age, tint.
var _fx: Array[Dictionary] = []
## Keycap hints show for a mouse and keyboard only, never for touch.
var pointer := PointerHints.new(DisplayServer.is_touchscreen_available())


func setup(game: GameSession) -> void:
	session = game
	session.planner.changed.connect(_refresh)
	session.turn_resolved.connect(_on_turn_resolved)
	session.screen_changed.connect(_on_screen_changed)
	session.tutorial.changed.connect(_on_tutorial_changed)
	_reset_view()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(delta: float) -> void:
	_time += delta
	_shake = maxf(0.0, _shake - delta * 14.0)
	_advance_snap(delta)
	position = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake + session.ledger_snap.frame(_snap_age).shake
	_update_bubbles(delta)
	_update_collapse(delta)
	_update_floaters(delta)
	_update_fx(delta)
	queue_redraw()


func _input(event: InputEvent) -> void:
	pointer.observe(event)


func _gui_input(event: InputEvent) -> void:
	if session == null:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		TapRouter.screen_tap(session, event.position, _first_row())
	elif event is InputEventMouseMotion:
		_hover = _destination_at(event.position)


func _draw() -> void:
	if session == null or session.screen != GameSession.SCREEN_DIVING:
		return
	var hud := HudModel.from(session)
	var preview := _representative_preview()
	var bar := O2BarModel.from(hud.o2, hud.max_o2, preview) if preview != null else O2BarModel.from(hud.o2, hud.max_o2, TurnReport.illegal("", null))
	TrenchPainter.paint(self, session, hud, _first_row(), diver_row, _destinations, _time, _collapse_frames(), DiverPose.pick(diver_row, _hurt_left))
	_draw_bubbles()
	_draw_fx()
	SideChromePainter.paint(self, hud, bar, _time, LedgerModel.for_dive(session).with_snap(session.ledger_snap.frame(_snap_age)))
	PreviewPainter.paint_strip(self, session)
	_draw_floaters()
	TrayPainter.paint(self, session, hud, _time)
	ConveyorPainter.paint(self, session, session.planner.display_slots(), _offsets, _time, pointer.keycaps_visible)
	PreviewPainter.paint_buttons(self, session, _time)
	_draw_alert_overlays(hud)
	TooltipPainter.paint(self, HazardTooltips.for_session(session, _hover), _first_row(), _time)
	TutorialPainter.paint(self, session.tutorial, _first_row(), _time)


## Counts the seconds since the last Salvage Press Confirm banked points, so the gauge
## can slam its gold home; runs while another screen is showing so the clock is
## already going when this one appears.
func _advance_snap(delta: float) -> void:
	if session.ledger_snap.serial != _snap_serial:
		_snap_serial = session.ledger_snap.serial
		_snap_age = 0.0
	_snap_age += delta


# --- what to show ---------------------------------------------------------------

## The row the diver is drawn on.
func _row_now() -> float:
	return float(session.run.trench.row_of(session.resolver().depth))


func _first_row() -> int:
	return TrenchLayout.first_visible_row(floori(diver_row), UiMetrics.VISIBLE_ROWS, TrenchLayout.total_rows(session.resolver()))


func _refresh() -> void:
	_destinations = session.planner.destinations()
	_hover = null
	var shown := session.planner.display_slots()
	if not _shown_slots.is_empty() and shown != _shown_slots:
		_slide_conveyor(_shown_slots, shown)
	_shown_slots = shown


func _reset_view() -> void:
	diver_row = _row_now()
	_dim = 0.0
	_offsets = [0.0, 0.0, 0.0, 0.0, 0.0]
	_shown_slots = session.planner.display_slots()
	_refresh()


## While previewing a non-targeted card, its report; for a targeted card, the
## hovered destination or else the nearest one.
func _representative_preview() -> TurnReport:
	var planner := session.planner
	if not planner.has_selection():
		return null
	if not planner.is_targeted():
		return planner.preview()
	if planner.focus != null:
		return planner.focus.report
	if _hover != null:
		return _hover.report
	return _destinations[0].report if not _destinations.is_empty() else null


func _destination_at(pos: Vector2) -> TurnPlanner.Destination:
	var row := UiMetrics.row_at(pos, _first_row())
	var column := UiMetrics.column_at(pos)
	for destination in _destinations:
		if destination.row == row and (destination.column == TrenchLayout.CENTRE or destination.column == column):
			return destination
	return null


# --- animation ----------------------------------------------------------------------

func _on_turn_resolved(report: TurnReport, cues: Array[int]) -> void:
	var stacked := {}
	for floater in TurnFloaters.for_turn(report, session.planner.last_o2_before, session.planner.last_relics_before):
		var above: int = stacked.get(floater.anchor, 0)
		stacked[floater.anchor] = above + 1
		_float(floater, above)
	if report.legal:
		var rows := absf(_row_now() - diver_row)
		var tween := create_tween()
		tween.tween_property(self, "diver_row", _row_now(), maxf(0.12, rows * 0.11))
	for cue in cues:
		_cue_visuals(cue)
	_refresh()


func _on_screen_changed(screen: int) -> void:
	if screen == GameSession.SCREEN_DIVING:
		_reset_view()
		var plan := session.run.last_collapse
		if plan != null and session.run.state.dive_number > 1:
			_begin_collapse(plan)
	else:
		_collapse_plan = null


## Every dive after the first opens with the trench settling: sand fades, the rest slides up.
func _begin_collapse(plan: CollapsePlan) -> void:
	if plan == _animated_plan:
		return
	_animated_plan = plan
	_collapse_plan = plan
	_collapse_time = 0.0


func _on_tutorial_changed() -> void:
	var prompt := session.tutorial.prompt()
	if prompt != null and prompt.step == TutorialCoach.Step.SONAR:
		_click_in(prompt.slot)
	var plan := session.tutorial.take_collapse()
	if plan != null:
		_begin_collapse(plan)


## A newly unlocked card clicks onto the belt from the right.
func _click_in(slot: int) -> void:
	var index := slot - 1
	if index < 0 or index >= _offsets.size():
		return
	_offsets[index] = UiMetrics.SLOT_WIDTH * 1.2
	var tween := create_tween()
	tween.tween_method(func(offset: float) -> void: _offsets[index] = offset, _offsets[index], 0.0, 0.45) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The collapse waits behind a pending gadget offer, so it is seen, not covered.
func _update_collapse(delta: float) -> void:
	if _collapse_plan == null or session.run.state.hand.has_pending_offer():
		return
	_collapse_time += delta
	if CollapseAnimation.is_finished(_collapse_time):
		_collapse_plan = null


func _collapse_frames() -> Array[CollapseAnimation.Frame]:
	if _collapse_plan == null:
		return []
	return CollapseAnimation.frames(_collapse_plan, CollapseAnimation.progress_at(_collapse_time))


func _cue_visuals(cue: int) -> void:
	match cue:
		FeedbackCues.MOVE, FeedbackCues.CURRENT:
			_burst(Vector2(UiMetrics.DIVER_X, _diver_y()), 6, Color(1, 1, 1, 0.6))
			_spawn_fx("bubbles", Vector2(UiMetrics.DIVER_X + 6.0, _diver_y() - 14.0))
		FeedbackCues.GRAB:
			_burst(Vector2(UiMetrics.DIVER_X, _diver_y()), 10, UiKit.GOLD)
			_spawn_fx("bubbles", Vector2(UiMetrics.DIVER_X + 14.0, _diver_y() - 8.0), Color(1, 0.95, 0.6, 0.95))
			_spawn_fx("pick_feedback", Vector2(UiMetrics.DIVER_X + 18.0, _diver_y() - 4.0), Color.WHITE, 2)
			_hitstop()
		FeedbackCues.DENIED:
			_hurt_left = DiverPose.HURT_TIME
			_shake = 1.5
			_flash = Color(1, 0.2, 0.2, 0.25)
			create_tween().tween_property(self, "_flash:a", 0.0, 0.25)
		FeedbackCues.EXTRACT:
			_flash = Color(1, 1, 1, 0.5)
			create_tween().tween_property(self, "_flash:a", 0.0, 0.45)
		FeedbackCues.BLACKOUT:
			_hurt_left = DiverPose.HURT_TIME * 2.0
			_spawn_fx("big_explosion" if PackArt.frame_count("big_explosion") > 0 else "explosion_small", Vector2(UiMetrics.DIVER_X + 4.0, _diver_y()))
			_shake = 4.0
			create_tween().tween_property(self, "_dim", 0.85, 0.35)


func _diver_y() -> float:
	return UiMetrics.TRENCH.position.y + (_row_now() - _first_row()) * UiMetrics.ROW_HEIGHT + 8.0


## 40 ms freeze-frame on a grab, ignoring the slowed time scale.
func _hitstop() -> void:
	Engine.time_scale = 0.05
	get_tree().create_timer(0.04, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)


## Cards that moved slide from where they were to where they are (180 ms, ease out).
func _slide_conveyor(before: Array[String], after: Array[String]) -> void:
	for new_index in after.size():
		var old_index := before.find(after[new_index])
		if old_index != -1 and old_index != new_index:
			var start := (old_index - new_index) * UiMetrics.SLOT_WIDTH
			var tween := create_tween()
			tween.tween_method(func(offset: float): _offsets[new_index] = offset, start, 0.0, 0.18) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _burst(at: Vector2, count: int, colour: Color) -> void:
	for i in count:
		_bubbles.append({"pos": at, "vel": Vector2(randf_range(-30, 30), randf_range(-45, -10)), "life": randf_range(0.4, 0.8), "colour": colour})


func _update_bubbles(delta: float) -> void:
	for bubble in _bubbles:
		bubble.pos += bubble.vel * delta
		bubble.life -= delta
	_bubbles = _bubbles.filter(func(b): return b.life > 0.0)


func _float(floater: TurnFloaters.Floater, above: int = 0) -> void:
	var at := UiMetrics.AIR_FLOATER if floater.anchor == TurnFloaters.AIR else Vector2(UiMetrics.DIVER_X + 8.0, _diver_y() - 12.0)
	at.y += FLOATER_STACK_GAP * above
	var tone: Color = PreviewPainter.TONES[floater.tone].lightened(0.3)
	_floaters.append({"text": floater.text, "pos": at, "life": 1.1, "colour": tone})


func _update_floaters(delta: float) -> void:
	for floater in _floaters:
		floater.pos.y -= 16.0 * delta
		floater.life -= delta
	_floaters = _floaters.filter(func(f: Dictionary) -> bool: return f.life > 0.0)


func _draw_floaters() -> void:
	for floater in _floaters:
		var colour: Color = floater.colour
		colour.a = clampf(floater.life * 2.0, 0.0, 1.0)
		UiKit.text(self, floater.pos + Vector2(1, 1), floater.text, 8, Color(0, 0, 0, colour.a * 0.7))
		UiKit.text(self, floater.pos, floater.text, 8, colour)


func _spawn_fx(name: String, at: Vector2, tint: Color = Color.WHITE, zoom: int = 1) -> void:
	if PackArt.frame_count(name) > 0:
		_fx.append({"name": name, "pos": at, "age": 0.0, "tint": tint, "zoom": zoom})


func _update_fx(delta: float) -> void:
	_hurt_left = maxf(0.0, _hurt_left - delta)
	for fx in _fx:
		fx.age += delta
	_fx = _fx.filter(func(fx: Dictionary) -> bool: return fx.age < PackArt.fx_duration(fx.name))


func _draw_fx() -> void:
	for fx in _fx:
		PackArt.draw_fx(self, fx.name, fx.pos, fx.age, fx.tint, fx.zoom)


func _draw_bubbles() -> void:
	for bubble in _bubbles:
		draw_circle(bubble.pos, 1.5, bubble.colour * Color(1, 1, 1, clampf(bubble.life * 2.0, 0.0, 1.0)))


func _draw_alert_overlays(hud: HudModel) -> void:
	EdgePulse.paint(self, Rect2(0, 0, 270, 480), hud.edge_pulse, _time)
	if hud.vignette > 0.0:
		var pulse := 0.5 + 0.5 * sin(_time * 7.0)
		var alpha := hud.vignette * (0.18 + 0.22 * pulse)
		for i in 5:
			var inset := i * 5.0
			draw_rect(Rect2(inset, inset, 270 - inset * 2, 480 - inset * 2), Color(0.85, 0.05, 0.1, alpha / (i + 1)), false, 5.0)
	if _flash.a > 0.0:
		draw_rect(Rect2(0, 0, 270, 480), _flash)
	if _dim > 0.0:
		draw_rect(Rect2(0, 0, 270, 480), Color(0, 0, 0, _dim))
