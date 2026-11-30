class_name IntermissionScreen
extends Control

## Submarine intermission: how the dive ended and the Reward Draft (one of three
## cards, chosen by the points banked on the dive). After a blackout there is no
## draft, only the way back down.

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
		TapRouter.intermission_tap(session, event.position)


func _draw() -> void:
	if session == null or session.screen != GameSession.SCREEN_INTERMISSION:
		return
	var state := session.run.state
	var summary := session.last_dive
	draw_rect(Rect2(0, 0, 270, 480), Color("#0B1D3A"))
	UiKit.text(self, Vector2(0, 24), "DIVE %d COMPLETE" % state.dive_number, 14, UiKit.INK, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	if summary.outcome == TurnResolver.OUTCOME_EXTRACTED:
		UiKit.text(self, Vector2(0, 44), "Surfaced: +%d Research Points" % summary.points_banked, 11, UiKit.GOOD, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		UiKit.text(self, Vector2(0, 44), "Blackout: %d pts left in the Ruin Stack" % summary.points_lost, 10, UiKit.BAD, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.star_label_centred(self, 135.0, 64.0, "%d / %d RP" % [state.research_points, state.level.quota], 12, UiKit.GOLD)
	UiKit.text(self, Vector2(0, 80), "%d dive(s) left" % session.run.dives_left(), 9, UiKit.DIM, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	if session.has_draft():
		_draft(summary)
	else:
		UiKit.button(self, UiMetrics.continue_rect(), "NEXT DIVE >>", true, true, 12)


func _draft(summary: GameSession.DiveSummary) -> void:
	UiKit.text(self, Vector2(0, 104), "REWARD DRAFT: pick one (%s)" % RewardModel.band_label(summary.points_banked), 8, UiKit.DIM, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	var rows := RewardModel.rows(session.run.draft)
	for i in rows.size():
		var rect := UiMetrics.reward_rect(i)
		UiKit.box(self, rect, Color("#16294A"), UiKit.GOOD)
		UiKit.text(self, rect.position + Vector2(8, 26), rows[i].title, 12, UiKit.INK)
		UiKit.text(self, rect.position + Vector2(8, 46), rows[i].detail, 8, UiKit.DIM)
