class_name ConveyorPainter
extends RefCounted

## The five-slot action conveyor in the bottom thumb zone, with recycle tabs,
## the elevated selected card and the ghost chevrons showing the shift.

## How far the selected card lifts (GDD: it elevates when previewed).
const RAISE := 8


static func paint(ci: CanvasItem, session: GameSession, slots: Array[String], offsets: Array[float], time: float) -> void:
	var planner := session.planner
	UiKit.box(ci, UiMetrics.CONVEYOR, Color("#0A101C"))
	var shifting := planner.ghost_slots()
	for slot in range(1, 6):
		var index := slot - 1
		var card_id := slots[index]
		var rect := UiMetrics.slot_rect(slot)
		rect.position.x += offsets[index]
		var selected := planner.slot == slot and not planner.recycling
		if selected:
			rect.position.y -= RAISE
		_card(ci, session, card_id, rect, selected, slot, shifting.has(slot))
		if slot >= 2:
			_recycle_tab(ci, planner, slot)
	if planner.has_selection() and not shifting.is_empty():
		UiKit.text(ci, Vector2(4, UiMetrics.CONVEYOR.position.y + 5), ">".repeat(shifting.size()), 10, UiKit.GOLD)


static func _card(ci: CanvasItem, session: GameSession, card_id: String, rect: Rect2, selected: bool, slot: int, will_shift: bool) -> void:
	var level := session.run.state.level_of(card_id)
	var body: Color = UiKit.CARD_COLOURS[card_id]
	UiKit.box(ci, rect, body.darkened(0.35) if not selected else body, UiKit.GOLD if level >= RunState.LEVEL_II else body.lightened(0.25))
	if selected:
		ci.draw_rect(rect.grow(1), UiKit.INK, false, 1.5)
	UiKit.text_in(ci, Rect2(rect.position, Vector2(rect.size.x, 34)), DisplayNames.card_short(card_id), 14, UiKit.INK)
	var strength := slot + (session.planner.batteries if selected else 0)
	UiKit.text_in(ci, Rect2(rect.position + Vector2(0, 34), Vector2(rect.size.x, 22)), "S=%d" % strength, 10, UiKit.GOLD if selected else UiKit.DIM)
	if level >= RunState.LEVEL_II:
		UiKit.text_in(ci, Rect2(rect.position + Vector2(0, 58), Vector2(rect.size.x, 14)), "II", 10, UiKit.GOLD)
	if will_shift:
		UiKit.text_in(ci, Rect2(rect.position + Vector2(0, 72), Vector2(rect.size.x, 14)), ">>", 9, UiKit.GOLD)


static func _recycle_tab(ci: CanvasItem, planner: TurnPlanner, slot: int) -> void:
	var active := planner.recycling and planner.slot == slot
	UiKit.bolt_button(ci, UiMetrics.recycle_tab_rect(slot), "R +1", true, active, 8)
