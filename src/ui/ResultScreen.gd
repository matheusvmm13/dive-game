class_name ResultScreen
extends Control

## End of the level: quota met or missed, and a button for the next one.

var session: GameSession

var _time: float = 0.0
var _age: float = 0.0


func setup(game: GameSession) -> void:
	session = game
	session.screen_changed.connect(func(screen: int) -> void:
		if screen == GameSession.SCREEN_RESULT:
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
		TapRouter.result_tap(session, event.position)


func _draw() -> void:
	if session == null or session.screen != GameSession.SCREEN_RESULT:
		return
	var state := session.run.state
	var won := session.won()
	AtmospherePainter.paint(self, Rect2(0, 0, 270, 480), DepthPalette.background(8 if won else 12), 6.0 if won else 12.0, _time)
	UiKit.text(self, Vector2(0, 80), "LEVEL COMPLETE", 8, UiKit.DIM, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	var slam := clampf(_age / 0.3, 0.0, 1.0)
	var tone := UiKit.GOOD if won else UiKit.BAD
	UiKit.text(self, Vector2(0, 130 - (1.0 - slam) * 16.0), DisplayNames.level_result(won), UiKit.LARGE, Color(tone, slam), 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	var bar := Rect2(30, 160, 210, 16)
	UiKit.box(self, bar, Color("#050A14"), UiKit.PANEL_EDGE)
	var share := clampf(float(state.research_points) / maxf(state.level.quota, 1.0), 0.0, 1.0) * clampf(_age / 0.8, 0.0, 1.0)
	draw_rect(Rect2(bar.position + Vector2(2, 2), Vector2((bar.size.x - 4.0) * share, bar.size.y - 4.0)), tone)
	var score := "%d / %d RP" % [state.research_points, state.level.quota]
	UiKit.text_in(self, bar, score, 8, UiKit.INK)
	UiKit.text(self, Vector2(0, 196), "%d OF %d DIVES USED" % [state.dive_number, state.level.dives], 8, UiKit.DIM, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	var caption := "TRENCH SEED %d" % session.seed_value
	if session.is_tutorial:
		caption = "LESSON %d OF %d: %s" % [session.tutorial_level, TutorialCampaign.LEVEL_COUNT, TutorialCampaign.title(session.tutorial_level).to_upper()]
	UiKit.text(self, Vector2(0, 212), caption, 8, UiKit.DIM, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.bevel(self, UiMetrics.result_button_rect(), Color("#1D4ED8"), Color(1, 1, 1, 0.4), Color(0, 0, 0, 0.4))
	UiKit.text_in(self, UiMetrics.result_button_rect(), session.result_label(), 12, UiKit.INK)
