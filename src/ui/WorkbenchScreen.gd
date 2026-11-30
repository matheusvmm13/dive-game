class_name WorkbenchScreen
extends Control

## The Salvage Press after a safe surface: a parchment row per backpack relic with
## BANK and MELT, the focused melted relic's three-option tray, the Brass Ledger Gauge
## (gold banked, ghost for the Banks chosen so far), and CONFIRM once every relic is assigned. All state is in WorkbenchModel.

var session: GameSession

var _time: float = 0.0
var _age: float = 0.0


func setup(game: GameSession) -> void:
	session = game
	session.screen_changed.connect(func(screen: int) -> void:
		if screen == GameSession.SCREEN_WORKBENCH:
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
		TapRouter.workbench_tap(session, event.position)


func _draw() -> void:
	if session == null or session.screen != GameSession.SCREEN_WORKBENCH or not session.has_workbench():
		return
	var model := WorkbenchModel.from(session)
	AtmospherePainter.paint(self, Rect2(0, 0, 270, 480), DepthPalette.background(8), 4.0, _time)
	var slam := clampf(_age / 0.25, 0.0, 1.0)
	UiKit.text(self, Vector2(0, 32 - (1.0 - slam) * 12.0), "SALVAGE PRESS", UiKit.LARGE, Color(UiKit.GOLD, slam), 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	var ledger := LedgerModel.for_press(session)
	LedgerPainter.paint_tube(self, Rect2(10, 44, 250, 16), ledger, _time)
	var bells_right := 10.0 + ledger.pips.size() * LedgerPainter.BELL_PITCH
	LedgerPainter.paint_bells(self, ledger, bells_right, 84.0, _time)
	_quota_line(model, ledger.pips.size())
	UiKit.text(self, Vector2(0, 74), "BANK = SCORE    MELT = NEW TOOL", 8, UiKit.INK, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	_bank_all(model)
	var count := model.rows.size()
	for row in model.rows:
		_row(row, count)
	if model.hidden > 0:
		UiKit.text(self, Vector2(10, UiMetrics.BENCH_TRAY_TOP - 8), "+%d MORE (BANK ALL TAKES THEM)" % model.hidden, 8, UiKit.INK)
	_tray(model)
	var ready := model.can_confirm
	UiKit.text(self, Vector2(0, 427), model.status, 8, UiKit.GOOD if ready else UiKit.WARN, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.button(self, UiMetrics.bench_confirm_rect(), "CONFIRM", ready, false, 12)
	TutorialPainter.paint(self, session.tutorial, 0, _time)


## "NEEDS 13 MORE" or "QUOTA REACHED" under the gauge: the preview in words.
func _quota_line(model: WorkbenchModel, ledger_pips: int) -> void:
	var text := "QUOTA REACHED WITH THIS BANK" if model.reaches_quota else "%d MORE RP TO THE QUOTA" % (model.quota - model.projected)
	UiKit.text(self, Vector2(10 + ledger_pips * LedgerPainter.BELL_PITCH + 6.0, 86), text, 8, UiKit.GOOD if model.reaches_quota else UiKit.DIM)


func _bank_all(model: WorkbenchModel) -> void:
	var undecided := model.remaining > 0
	UiKit.button(self, UiMetrics.bench_bank_all_rect(), "BANK ALL", undecided, false, 8)


func _row(row: WorkbenchModel.Row, count: int) -> void:
	var rect := UiMetrics.bench_row_rect(row.index, count)
	UiKit.parchment(self, rect, UiKit.GOLD if row.focused else UiKit.BRASS_DARK)
	var middle := rect.get_center().y
	BadgePainter.paint(self, row.badge, Vector2(rect.position.x + 11, middle), _time)
	var cartouche := Rect2(rect.position.x + 22, middle - 5, UiKit.text_width(row.numeral, 8) + 3, 10)
	draw_rect(cartouche, UiKit.BRASS_SHADOW)
	draw_rect(cartouche.grow(-1), row.badge.colour)
	UiKit.text_in(self, cartouche, row.numeral, 8, UiKit.PARCHMENT_INK)
	var x := cartouche.end.x + 5
	var figure := "%d" % row.points
	UiKit.number(self, Vector2(x, middle + 4), figure, 11, UiKit.PARCHMENT_INK)
	UiKit.text(self, Vector2(x + UiKit.number_width(figure, 11) + 2, middle + 3), "PTS", 8, UiKit.PARCHMENT_INK)
	var bank := UiMetrics.bench_bank_rect(row.index, count)
	var melt := UiMetrics.bench_melt_rect(row.index, count)
	UiKit.button(self, bank, "BANK", true, row.choice == Workbench.Choice.BANK, 8)
	var melted := row.choice == Workbench.Choice.MELT and not row.needs_pick
	UiKit.button(self, melt, "MELT", true, melted, 8)
	if row.needs_pick:
		var pulse := 0.5 + 0.5 * sin(_time * 8.0)
		draw_rect(melt, Color(UiKit.WARN, 0.4 + 0.6 * pulse), false, 2.0)


func _tray(model: WorkbenchModel) -> void:
	var top := UiMetrics.BENCH_TRAY_TOP
	if model.focus < 0:
		var hint := UiMetrics.bench_tray_rect(0).merge(UiMetrics.bench_tray_rect(UiMetrics.BENCH_TRAY_OPTIONS - 1))
		UiKit.brass_frame(self, hint, UiKit.BRASS_SHADOW)
		UiKit.text(self, Vector2(0, hint.get_center().y - 2), "TAP MELT ON A RELIC TO SEE", 8, UiKit.DIM, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
		UiKit.text(self, Vector2(0, hint.get_center().y + 9), "THE THREE TOOLS IT BECOMES", 8, UiKit.DIM, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var title := "BETTER TRAY: PICK ONE" if model.tray_better else "MELT: PICK ONE COMMON GADGET"
	UiKit.text(self, Vector2(0, top - 4), title, 8, UiKit.GOLD if model.tray_better else UiKit.INK, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	for i in model.tray.size():
		_option(model.tray[i], UiMetrics.bench_tray_rect(i))


func _option(option: WorkbenchModel.Option, rect: Rect2) -> void:
	UiKit.brass_frame(self, rect, UiKit.ACTIVE_FILL if option.selected else UiKit.BRASS_SHADOW)
	if option.selected:
		draw_rect(rect, UiKit.GOLD, false, 1.0)
	RewardArt.paint(self, option.card, rect.position + Vector2(22, rect.size.y / 2.0), _time)
	UiKit.text(self, rect.position + Vector2(42, 12), option.title.to_upper(), 8, UiKit.INK)
	var lines := UiKit.wrap_lines(option.detail.to_upper(), 8, rect.size.x - 50.0)
	for i in mini(lines.size(), 2):
		UiKit.text(self, rect.position + Vector2(42, 22 + i * 9), lines[i], 8, UiKit.DIM)
