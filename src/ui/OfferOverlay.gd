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
	UiKit.box(self, Rect2(15, 104, 240, 280), Color("#0F1C33"), UiKit.GOOD)
	UiKit.text(self, Vector2(0, 126), "GADGETS FOUND", 13, UiKit.INK, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.text(self, Vector2(0, 142), "Keep up to %d" % _model.keep_limit, 9, UiKit.DIM, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	for i in _model.options.size():
		var rect := UiMetrics.offer_option_rect(i)
		var kept := _model.kept.has(i)
		UiKit.box(self, rect, Color("#1D4ED8") if kept else Color("#16294A"), UiKit.GOLD if kept else UiKit.PANEL_EDGE)
		UiKit.text(self, rect.position + Vector2(8, 14), DisplayNames.gadget(_model.options[i]), 10, UiKit.INK)
		UiKit.text(self, rect.position + Vector2(8, 27), DisplayNames.gadget_hint(_model.options[i]), 7, UiKit.DIM)
	if not _model.hand.is_empty():
		UiKit.text(self, Vector2(25, 288), "Your hand (tap to discard)", 8, UiKit.DIM)
	for j in _model.hand.size():
		var rect := UiMetrics.offer_hand_rect(j)
		var dropped := _model.discarded.has(j)
		UiKit.box(self, rect, Color("#7F1D1D") if dropped else Color("#16294A"), UiKit.BAD if dropped else UiKit.PANEL_EDGE)
		UiKit.text_in(self, rect, DisplayNames.gadget(_model.hand[j]).substr(0, 9), 8, UiKit.INK)
	UiKit.button(self, UiMetrics.offer_done_rect(), "DONE", _model.can_finish(), _model.can_finish(), 11)
