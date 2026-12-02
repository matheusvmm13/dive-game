class_name IntermissionScreen
extends Control

## The pause between dives when there is nothing to press: a blackout (the relics
## wait in the Ruin Stack) or a safe return with an empty backpack. Shows what
## happened, the Archive Point gauge, the dives left, and CONTINUE. A surfaced
## backpack goes to the Salvage Press instead, and a blackout on the last dive is the
## end-of-run result screen.

var session: GameSession

var _age: float = 0.0
var _time: float = 0.0


func setup(game: GameSession) -> void:
	session = game
	session.screen_changed.connect(func(screen: int) -> void:
		if screen == GameSession.SCREEN_INTERMISSION:
			_age = 0.0)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(delta: float) -> void:
	if visible:
		_time += delta
		_age += delta
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if session != null and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		TapRouter.intermission_tap(session, event.position)


func _draw() -> void:
	if session == null or session.screen != GameSession.SCREEN_INTERMISSION:
		return
	var state := session.run.state
	var summary := session.last_dive
	var surfaced := summary.outcome == TurnResolver.OUTCOME_EXTRACTED
	AtmospherePainter.paint(self, Rect2(0, 0, 270, 480), DepthPalette.background(surfaced as int * 2 + 6), 4.0, _time)
	if state.stratum_index >= 1:
		UiKit.text(self, Vector2(0, 22), state.level.stratum_name.to_upper(), 8, UiKit.DIM, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	var tone := UiKit.GOOD if surfaced else UiKit.BAD
	var slam := clampf(_age / 0.25, 0.0, 1.0)
	UiKit.text(self, Vector2(0, 38 - (1.0 - slam) * 14.0), "SURFACED!" if surfaced else "BLACKOUT!", UiKit.LARGE, Color(tone, slam), 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	var caption := "EMPTY-HANDED: NOTHING TO PRESS" if surfaced else _lost_line(summary)
	UiKit.text(self, Vector2(0, 54), caption, 8, UiKit.INK, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	if not surfaced:
		UiKit.text(self, Vector2(0, 66), "IT WAITS ON THE BOTTOM TILE", 8, UiKit.DIM, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	var ledger := LedgerModel.for_level(session)
	LedgerPainter.paint_tube(self, Rect2(10, 76, 250, 16), ledger, _time)
	_dives(state, ledger)
	if not surfaced:
		_ruin_note()
	UiKit.button(self, UiMetrics.continue_rect(), "CONTINUE >>", true, false, 12)


static func _lost_line(summary: RunSession.DiveSummary) -> String:
	var relics := "%d RELIC%s" % [summary.relics_lost, "" if summary.relics_lost == 1 else "S"]
	return "%s, %d PTS DROPPED IN THE RUIN STACK" % [relics, summary.points_lost]


func _dives(_state: RunState, ledger: LedgerModel) -> void:
	var left := session.run.dives_left()
	UiKit.number(self, Vector2(10, 105), "%d" % left, 11, UiKit.INK)
	UiKit.text(self, Vector2(10 + UiKit.number_width("%d" % left, 11) + 4, 104), "DIVE%s LEFT" % ("" if left == 1 else "S"), 8, UiKit.DIM)
	LedgerPainter.paint_bells(self, ledger, 260.0, 102.0, _time)


func _ruin_note() -> void:
	var lines := UiKit.wrap_lines("YOUR RELICS SIT IN ONE RUIN STACK ON THE BOTTOM TILE. SALVAGE IT NEXT DIVE (STRENGTH FOR ITS HIGHEST DOT, ONE BACKPACK SLOT).", 8, 230.0)
	var y := 170.0
	for line in lines:
		UiKit.text(self, Vector2(0, y), line, 8, UiKit.INK, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
		y += 10.0
	var base := Vector2(135, 290)
	for i in 3:
		draw_rect(Rect2(base.x - 16 + i * 4, base.y - i * 8, 32 - i * 8, 8), Color("#B45309").lightened(i * 0.1))
		draw_rect(Rect2(base.x - 16 + i * 4, base.y - i * 8, 32 - i * 8, 2), UiKit.GOLD)
