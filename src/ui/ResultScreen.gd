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
	UiKit.brass_frame(self, bar, UiKit.GLASS)
	var share := clampf(float(state.research_points) / maxf(state.level.quota, 1.0), 0.0, 1.0) * clampf(_age / 0.8, 0.0, 1.0)
	draw_rect(Rect2(bar.position + Vector2(3, 3), Vector2((bar.size.x - 6.0) * share, bar.size.y - 6.0)), tone)
	var score := "%d / %d" % [state.research_points, state.level.quota]
	var score_width := UiKit.number_width(score, 11) + UiKit.text_width("RP", 8) + 8.0
	var plate := Rect2(bar.get_center().x - score_width / 2.0, bar.position.y + 3, score_width, bar.size.y - 6)
	draw_rect(plate, Color(UiKit.GLASS, 0.85))
	UiKit.number(self, plate.position + Vector2(3, 9), score, 11, UiKit.INK)
	UiKit.text(self, plate.position + Vector2(3 + UiKit.number_width(score, 11) + 3, 8), "RP", 8, UiKit.DIM)
	var dives := "%d OF %d" % [state.dive_number, state.level.dives]
	var dives_width := UiKit.number_width(dives, 11) + UiKit.text_width(" DIVES USED", 8)
	var dives_left := (270.0 - dives_width) / 2.0
	UiKit.number(self, Vector2(dives_left, 197), dives, 11, UiKit.INK)
	UiKit.text(self, Vector2(dives_left + UiKit.number_width(dives, 11), 196), " DIVES USED", 8, UiKit.DIM)
	var caption := "TRENCH SEED %d" % session.seed_value
	if session.is_tutorial:
		caption = "LESSON %d OF %d: %s" % [session.tutorial_level, TutorialCampaign.LEVEL_COUNT, TutorialCampaign.title(session.tutorial_level).to_upper()]
	UiKit.text(self, Vector2(0, 212), caption, 8, UiKit.DIM, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.button(self, UiMetrics.result_button_rect(), session.result_label(), true, false, 12)
