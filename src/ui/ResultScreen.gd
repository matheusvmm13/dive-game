class_name ResultScreen
extends Control

## End of the level: quota met or missed, and a button for another level.

var session: GameSession


func setup(game: GameSession) -> void:
	session = game


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if session != null and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		TapRouter.result_tap(session, event.position)


func _draw() -> void:
	if session == null or session.screen != GameSession.SCREEN_RESULT:
		return
	var state := session.run.state
	var won := session.won()
	draw_rect(Rect2(0, 0, 270, 480), Color("#070C1A"))
	UiKit.text(self, Vector2(0, 90), "LEVEL COMPLETE", 14, UiKit.DIM, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.text(self, Vector2(0, 160), DisplayNames.level_result(won), 24, UiKit.GOOD if won else UiKit.BAD, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.star_label_centred(self, 135.0, 200.0, "%d / %d RP" % [state.research_points, state.level.quota], 14, UiKit.GOLD)
	UiKit.text(self, Vector2(0, 224), "%d of %d dives used" % [state.dive_number, state.level.dives], 9, UiKit.DIM, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	var caption := "Trench seed %d" % session.seed_value
	if session.is_tutorial:
		caption = "Lesson %d of %d: %s" % [session.tutorial_level, TutorialCampaign.LEVEL_COUNT, TutorialCampaign.title(session.tutorial_level)]
	UiKit.text(self, Vector2(0, 252), caption, 9, UiKit.DIM, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.button(self, UiMetrics.result_button_rect(), session.result_label(), true, true, 12)
