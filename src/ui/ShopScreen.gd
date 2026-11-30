class_name ShopScreen
extends Control

## Submarine intermission: how the dive ended, upgrades, gear, next dive.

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
		TapRouter.shop_tap(session, event.position)


func _draw() -> void:
	if session == null or session.screen != GameSession.SCREEN_SHOP:
		return
	var state := session.run.state
	draw_rect(Rect2(0, 0, 270, 480), Color("#0B1D3A"))
	UiKit.text(self, Vector2(0, 24), "DIVE %d COMPLETE" % state.dive_number, 14, UiKit.INK, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	var summary := session.last_dive
	if summary.outcome == TurnResolver.OUTCOME_EXTRACTED:
		UiKit.text(self, Vector2(0, 44), "Extracted: +%d pts banked" % summary.points_banked, 11, UiKit.GOOD, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		UiKit.text(self, Vector2(0, 44), "Blackout: %d pts of loot left on the Ruin Stack" % summary.points_lost, 10, UiKit.BAD, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.text(self, Vector2(0, 62), "★ %d / %d pts" % [state.banked_points, Quota.BRONZE_MIN], 12, UiKit.GOLD, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.text(self, Vector2(10, 79), "UPGRADES", 9, UiKit.DIM)
	var rows := ShopModel.upgrades(state)
	for i in rows.size():
		_upgrade_row(rows[i], UiMetrics.shop_upgrade_rect(i))
	UiKit.text(self, Vector2(10, 241), "GEAR OFFERS", 9, UiKit.DIM)
	var gear := ShopModel.gear(state, session.shop_offers)
	for i in gear.size():
		_gear_row(gear[i], UiMetrics.shop_gear_rect(i))
	UiKit.button(self, UiMetrics.shop_next_rect(), "NEXT DIVE ▶", true, true, 12)


func _upgrade_row(row: ShopModel.UpgradeRow, rect: Rect2) -> void:
	var label := "%s  →  %s" % [DisplayNames.card(row.card_id), DisplayNames.card_upgrade(row.card_id)]
	UiKit.box(self, rect, Color("#16294A") if row.affordable else Color("#0F1C33"), UiKit.PANEL_EDGE)
	UiKit.text(self, rect.position + Vector2(6, 16), label, 9, UiKit.INK if row.affordable or row.upgraded else UiKit.DIM)
	var tag := "LEVEL II" if row.upgraded else ("%d pts" % row.cost if row.cost != -1 else "MAX")
	UiKit.text(self, rect.position + Vector2(0, 16), tag, 9, UiKit.GOLD if row.affordable else UiKit.DIM, rect.size.x - 6, HORIZONTAL_ALIGNMENT_RIGHT)


func _gear_row(row: ShopModel.GearRow, rect: Rect2) -> void:
	UiKit.box(self, rect, Color("#16294A") if row.affordable else Color("#0F1C33"), UiKit.PANEL_EDGE)
	UiKit.text(self, rect.position + Vector2(6, 13), DisplayNames.gear(row.gear_id), 10, UiKit.INK if row.affordable or row.owned else UiKit.DIM)
	UiKit.text(self, rect.position + Vector2(6, 25), DisplayNames.gear_effect(row.gear_id), 8, UiKit.DIM)
	var tag := "OWNED" if row.owned else "%d pts" % row.cost
	UiKit.text(self, rect.position + Vector2(0, 17), tag, 9, UiKit.GOLD if row.affordable else UiKit.DIM, rect.size.x - 6, HORIZONTAL_ALIGNMENT_RIGHT)
