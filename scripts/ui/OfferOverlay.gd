class_name OfferOverlay
extends Control

## Modal "you drew gadgets" dialog. Shown whenever the hand has a pending offer.

var session: GameSession
var _model: OfferModel = null


func setup(game: GameSession) -> void:
	session = game


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(_delta: float) -> void:
	var pending := session != null and session.run.state.hand.has_pending_offer() and session.screen == GameSession.SCREEN_DIVING
	if pending and _model == null:
		_model = OfferModel.new(session)
	elif not pending:
		_model = null
	visible = pending
	if pending:
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if _model != null and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if TapRouter.offer_tap(_model, event.position):
			_model = null


func _draw() -> void:
	if _model == null:
		return
	draw_rect(Rect2(0, 0, 270, 480), Color(0, 0, 0, 0.72))
	UiKit.brass_frame(self, Rect2(15, 104, 240, 280), UiKit.PANEL)
	UiKit.text(self, Vector2(0, 128), "GADGETS FOUND", UiKit.LARGE, UiKit.INK, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.text(self, Vector2(0, 142), "KEEP UP TO %d" % _model.keep_limit, 8, UiKit.DIM, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	for i in _model.options.size():
		var rect := UiMetrics.offer_option_rect(i)
		var kept := _model.kept.has(i)
		UiKit.well(self, rect, UiKit.ACTIVE_FILL if kept else UiKit.BRASS_SHADOW)
		if kept:
			draw_rect(rect, UiKit.GOLD, false, 1.0)
		UiKit.bolt(self, rect.position + Vector2(13, rect.size.y / 2.0), 6.0, UiKit.GOLD if kept else UiKit.DIM)
		UiKit.text(self, rect.position + Vector2(28, 14), DisplayNames.gadget(_model.options[i]).to_upper(), 8, UiKit.INK)
		UiKit.text(self, rect.position + Vector2(28, 26), DisplayNames.gadget_hint(_model.options[i]).to_upper().left(30), 8, UiKit.DIM)
	if not _model.hand.is_empty():
		UiKit.text(self, Vector2(25, 288), "YOUR HAND (TAP TO DISCARD)", 8, UiKit.DIM)
	for j in _model.hand.size():
		var rect := UiMetrics.offer_hand_rect(j)
		var dropped := _model.discarded.has(j)
		UiKit.well(self, rect, Color("#6A2018") if dropped else UiKit.BRASS_SHADOW)
		if dropped:
			draw_rect(rect, UiKit.BAD, false, 1.0)
		var lines := UiKit.wrap_lines(DisplayNames.gadget(_model.hand[j]).to_upper(), 8, rect.size.x - 6.0)
		var y := rect.position.y + (rect.size.y - lines.size() * 10.0) / 2.0 + 8.0
		for line in lines:
			UiKit.text(self, Vector2(rect.position.x, y), line, 8, UiKit.INK, rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)
			y += 10.0
	var ready := _model.can_finish()
	UiKit.button(self, UiMetrics.offer_done_rect(), "DONE", ready, false, 12)
