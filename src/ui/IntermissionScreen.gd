class_name IntermissionScreen
extends Control

## Submarine intermission: how the dive ended and the Reward Draft (one of three
## cards, chosen by the points banked on the dive). After a blackout there is no
## draft, only the way back down. The title slams in and the cards rise one by one.

const CARD_STAGGER := 0.12
const CARD_RISE := 0.3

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
	var tone := UiKit.GOOD if surfaced else UiKit.BAD
	var slam := clampf(_age / 0.25, 0.0, 1.0)
	var title := "SURFACED!" if surfaced else "BLACKOUT!"
	UiKit.text(self, Vector2(0, 38 - (1.0 - slam) * 14.0), title, UiKit.LARGE, Color(tone, slam), 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	var caption := "+%d RESEARCH POINTS BANKED" % summary.points_banked if surfaced else "%d PTS DROPPED IN THE RUIN STACK" % summary.points_lost
	UiKit.text(self, Vector2(0, 54), caption, 8, UiKit.INK, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	if not surfaced:
		UiKit.text(self, Vector2(0, 66), "IT WAITS ON THE BOTTOM TILE", 8, UiKit.DIM, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	_progress(state)
	if session.has_draft():
		_draft(summary)
	else:
		_ruin_note(surfaced)
		UiKit.bevel(self, UiMetrics.continue_rect(), Color("#1D4ED8"), Color(1, 1, 1, 0.4), Color(0, 0, 0, 0.4))
		UiKit.text_in(self, UiMetrics.continue_rect(), "NEXT DIVE >>", 12, UiKit.INK)


func _progress(state: RunState) -> void:
	var bar := Rect2(10, 76, 250, 16)
	UiKit.box(self, bar, Color("#050A14"), UiKit.PANEL_EDGE)
	var share := clampf(float(state.research_points) / maxf(state.level.quota, 1.0), 0.0, 1.0)
	draw_rect(Rect2(bar.position + Vector2(2, 2), Vector2((bar.size.x - 4.0) * share, bar.size.y - 4.0)), UiKit.GOLD)
	UiKit.text(self, bar.position + Vector2(5, 12), "RP %d/%d" % [state.research_points, state.level.quota], 8, Color(0, 0, 0, 0.7))
	UiKit.text(self, bar.position + Vector2(4, 11), "RP %d/%d" % [state.research_points, state.level.quota], 8, UiKit.INK)
	var left := session.run.dives_left()
	UiKit.text(self, Vector2(10, 104), "%d DIVE%s LEFT" % [left, "" if left == 1 else "S"], 8, UiKit.DIM)
	for i in state.level.dives:
		draw_circle(Vector2(256 - i * 10, 101), 3.0, UiKit.GOOD if i < left else UiKit.PANEL_EDGE)


func _draft(summary: GameSession.DiveSummary) -> void:
	UiKit.text(self, Vector2(0, 124), "REWARD DRAFT: PICK ONE", 8, UiKit.INK, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.text(self, Vector2(0, 135), RewardModel.band_label(summary.points_banked).to_upper(), 8, UiKit.DIM, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	var rows := RewardModel.rows(session.run.draft)
	for i in rows.size():
		var rise := clampf((_age - i * CARD_STAGGER - 0.1) / CARD_RISE, 0.0, 1.0)
		var eased := 1.0 - pow(1.0 - rise, 3.0)
		var rect := UiMetrics.reward_rect(i)
		rect.position.y += (1.0 - eased) * 24.0
		var alpha := eased
		UiKit.bevel(self, rect, Color(Color("#16294A"), alpha), Color(1, 1, 1, 0.14 * alpha), Color(0, 0, 0, 0.4 * alpha))
		draw_rect(rect, Color(UiKit.GOOD, alpha), false, 1.0)
		RewardArt.paint(self, session.run.draft[i], rect.position + Vector2(24, rect.size.y / 2.0), _time)
		UiKit.text(self, rect.position + Vector2(46, 22), rows[i].title.to_upper(), 8, Color(UiKit.INK, alpha))
		UiKit.paragraph(self, rect.position + Vector2(46, 35), rows[i].detail.to_upper(), 8, Color(UiKit.DIM, alpha), rect.size.x - 54.0)


func _ruin_note(surfaced: bool) -> void:
	if surfaced:
		return
	var lines := UiKit.wrap_lines("YOUR RELICS SIT IN ONE RUIN STACK ON THE BOTTOM TILE. SALVAGE IT NEXT DIVE (STRENGTH FOR ITS HIGHEST DOT, ONE BACKPACK SLOT).", 8, 230.0)
	var y := 170.0
	for line in lines:
		UiKit.text(self, Vector2(0, y), line, 8, UiKit.INK, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
		y += 10.0
	var base := Vector2(135, 290)
	for i in 3:
		draw_rect(Rect2(base.x - 16 + i * 4, base.y - i * 8, 32 - i * 8, 8), Color("#B45309").lightened(i * 0.1))
		draw_rect(Rect2(base.x - 16 + i * 4, base.y - i * 8, 32 - i * 8, 2), UiKit.GOLD)
