class_name ConveyorPainter
extends RefCounted

## The action conveyor in the bottom thumb zone. Each card shows its name, a drawn
## icon, and its power (= its slot) as the big number; the selected card lifts, and
## the cards that will slide right show the strength they grow into.

## How far the selected card lifts (GDD: it elevates when previewed).
const RAISE := 8
const RAIL_Y := 24.0


static func paint(ci: CanvasItem, session: GameSession, slots: Array[String], offsets: Array[float], time: float) -> void:
	var planner := session.planner
	var panel := UiMetrics.CONVEYOR
	UiKit.bevel(ci, panel, Color("#0A101C"), Color(1, 1, 1, 0.08), Color(0, 0, 0, 0.4))
	_rail(ci, panel, time)
	var growth := {}
	for pair in planner.shift_preview():
		growth[pair.x] = pair.y
	for slot in range(1, 6):
		var index := slot - 1
		if index >= slots.size():
			_empty_slot(ci, slot)
			continue
		var rect := UiMetrics.slot_rect(slot)
		rect.position.x += offsets[index]
		var selected := planner.slot == slot and not planner.flushing
		if selected:
			rect.position.y -= RAISE
		_card(ci, session, slots[index], rect, selected, slot, growth.get(slot, 0), time)
	if session.tutorial.permits_flush():
		for slot in FlushLabels.tab_slots(session.resolver().conveyor):
			_flush_tab(ci, planner, session.resolver().conveyor, slot)


## The moving belt: slow ticks drift right along a rail.
static func _rail(ci: CanvasItem, panel: Rect2, time: float) -> void:
	var y := panel.position.y + RAIL_Y
	ci.draw_rect(Rect2(panel.position.x, y, panel.size.x, 3), Color("#1A2740"))
	var drift := fposmod(time * 14.0, 8.0)
	for i in range(-1, int(panel.size.x / 8.0) + 1):
		ci.draw_rect(Rect2(panel.position.x + i * 8.0 + drift, y + 1, 3, 1), Color("#2F466B"))


static func _empty_slot(ci: CanvasItem, slot: int) -> void:
	var rect := UiMetrics.slot_rect(slot)
	ci.draw_rect(rect, Color("#0D1526"))
	ci.draw_rect(rect, Color("#1B2A44"), false, 1.0)
	UiKit.text_in(ci, rect, "%d" % slot, 8, Color("#2A3B5C"))


static func _card(ci: CanvasItem, session: GameSession, card_id: String, rect: Rect2, selected: bool, slot: int, grows_to: int, time: float) -> void:
	var level := session.run.state.level_of(card_id)
	var body: Color = UiKit.CARD_COLOURS[card_id]
	var fill := body.darkened(0.55) if not selected else body.darkened(0.15)
	if selected:
		ci.draw_rect(rect.grow(3), Color(UiKit.GOLD, 0.25))
	UiKit.bevel(ci, rect, fill, Color(1, 1, 1, 0.22), Color(0, 0, 0, 0.45))
	ci.draw_rect(rect, UiKit.GOLD if level >= RunState.LEVEL_II else body.lightened(0.2), false, 1.0)
	if selected:
		ci.draw_rect(rect.grow(1), UiKit.INK, false, 1.0)
	UiKit.text_in(ci, Rect2(rect.position + Vector2(0, 2), Vector2(rect.size.x, 10)), DisplayNames.card_label(card_id), 8, UiKit.INK if selected else Color("#B7C7DC"))
	CardArt.paint(ci, card_id, Rect2(rect.position + Vector2(0, 14), Vector2(rect.size.x, 34)), body.lightened(0.45), time, selected)
	var strength := slot + (session.planner.batteries if selected else 0)
	var number_colour := UiKit.GOLD if selected else UiKit.INK
	UiKit.text_in(ci, Rect2(rect.position + Vector2(0, 50), Vector2(rect.size.x, 18)), "%d" % strength, UiKit.LARGE, number_colour)
	UiKit.text_in(ci, Rect2(rect.position + Vector2(0, 68), Vector2(rect.size.x, 10)), "POWER", 8, Color(1, 1, 1, 0.45))
	if level >= RunState.LEVEL_II:
		UiKit.bevel(ci, Rect2(rect.end.x - 15, rect.position.y + 13, 13, 9), UiKit.GOLD.darkened(0.2))
		UiKit.text_in(ci, Rect2(rect.end.x - 15, rect.position.y + 13, 13, 9), "II", 8, Color("#1F1300"))
	if grows_to > 0:
		UiKit.text_in(ci, Rect2(rect.position + Vector2(0, 78), Vector2(rect.size.x, 10)), "%d>%d" % [slot, grows_to], 8, UiKit.GOLD)


## One flush tab: gold for the Slot 5 battery flush, blue for the 3 and 4 cycles.
static func _flush_tab(ci: CanvasItem, planner: TurnPlanner, conveyor: ConveyorState, slot: int) -> void:
	var rect := UiMetrics.flush_tab_rect(slot)
	var active := planner.flushing and planner.slot == slot
	var battery := ConveyorState.earns_battery(slot)
	var fill := Color("#5B4300") if battery else Color("#1E3A5F")
	if active:
		fill = Color("#B45309") if battery else Color("#2563EB")
	UiKit.bevel(ci, rect, fill)
	ci.draw_rect(rect, UiKit.GOLD if battery else UiKit.GOOD, false, 1.0)
	UiKit.text_in(ci, rect, FlushLabels.for_slot(slot), 8, UiKit.GOLD if battery else UiKit.INK)
	if FlushLabels.battery_wasted(slot, conveyor):
		ci.draw_line(rect.position + Vector2(2, rect.size.y - 2), rect.end - Vector2(2, 2), Color(UiKit.WARN, 0.8), 1.0)
