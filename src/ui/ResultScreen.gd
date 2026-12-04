class_name ResultScreen
extends Control

## End of the level: QUOTA MET, QUOTA FAILED, or BLACKOUT on the last dive, the
## Archive Point gauge, a short haul summary, and the buttons (RETRY LEVEL and NEW
## LEVEL after a loss, one button after a win or a lesson).

var session: GameSession

var _time: float = 0.0
var _age: float = 0.0
var _snap_age: float = 0.0
var _snap_serial: int = 0


func setup(game: GameSession) -> void:
	session = game
	session.screen_changed.connect(func(screen: int) -> void:
		if screen == GameSession.SCREEN_RESULT:
			_age = 0.0)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(delta: float) -> void:
	if session != null and session.ledger_snap.serial != _snap_serial:
		_snap_serial = session.ledger_snap.serial
		_snap_age = 0.0
	_snap_age += delta
	position = session.ledger_snap.frame(_snap_age).shake if session != null else Vector2.ZERO
	if visible:
		_time += delta
		_age += delta
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if session != null and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		TapRouter.result_tap(session, event.position)


func _draw() -> void:
	if session == null or session.screen != GameSession.SCREEN_RESULT:
		return
	var model := ResultModel.from(session)
	var state := session.run.state
	var tone := UiKit.GOOD if model.good else UiKit.BAD
	var blackout := model.kind == ResultModel.Kind.BLACKOUT
	AtmospherePainter.paint(self, Rect2(0, 0, 270, 480), DepthPalette.background(8 if model.good else 12), 6.0 if model.good else 12.0, _time)
	UiKit.text(self, Vector2(0, 62), "LEVEL COMPLETE" if model.good else "END OF RUN", 8, UiKit.DIM, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	var slam := clampf(_age / 0.3, 0.0, 1.0)
	UiKit.text(self, Vector2(0, 100 - (1.0 - slam) * 16.0), model.title, UiKit.LARGE, Color(tone, slam), 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.text(self, Vector2(0, 118), model.subtitle, 8, UiKit.INK, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	var ledger := LedgerModel.for_level(session).with_snap(session.ledger_snap.frame(_snap_age))
	LedgerPainter.paint_tube(self, Rect2(30, 134, 210, 16), ledger, _time)
	LedgerPainter.paint_bells(self, ledger, 240.0, 160.0, _time)
	if blackout:
		_wreck()
	_lines(model)
	var count := model.buttons.size()
	for i in count:
		UiKit.button(self, UiMetrics.result_button_rect(i, count), model.buttons[i].label, true, false, 12)


func _lines(model: ResultModel) -> void:
	var y := 176.0
	for line in model.lines:
		UiKit.text(self, Vector2(0, y), line, 8, UiKit.INK, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
		y += 12.0
	var caption := "TRENCH SEED %d" % session.seed_value
	if session.run.state.stratum_index >= 1:
		caption = session.run.state.level.stratum_name.to_upper()
		if session.run.run_over:
			caption = "RUN OVER"
	if session.is_tutorial:
		caption = "LESSON %d OF %d: %s" % [session.tutorial_level, TutorialCampaign.LEVEL_COUNT, TutorialCampaign.title(session.tutorial_level).to_upper()]
	UiKit.text(self, Vector2(0, y + 6), caption, 8, UiKit.DIM, 270.0, HORIZONTAL_ALIGNMENT_CENTER)


## The Ruin Stack the run ends beside.
func _wreck() -> void:
	var base := Vector2(135, 330)
	for i in 3:
		draw_rect(Rect2(base.x - 16 + i * 4, base.y - i * 8, 32 - i * 8, 8), Color("#B45309").lightened(i * 0.1))
		draw_rect(Rect2(base.x - 16 + i * 4, base.y - i * 8, 32 - i * 8, 2), UiKit.GOLD)
