class_name ConveyorPainter
extends RefCounted

## The action conveyor in the bottom thumb zone. Each card shows its name, a drawn
## icon, and its power (= its slot) as the big number; the selected card lifts, and
## the cards that will slide right show the strength they grow into. The belt runs in a
## brass-and-wood rack: timber bays, one per slot, between brass posts.

## How far the selected card lifts (GDD: it elevates when previewed).
const RAISE := 8
const RAIL_Y := 24.0

const TIMBER := Color("#2b1d14")
const TIMBER_LIGHT := Color("#3d2a1c")
const TIMBER_DARK := Color("#1a110b")


static func paint(ci: CanvasItem, session: GameSession, slots: Array[String], offsets: Array[float], time: float) -> void:
	var planner := session.planner
	var panel := UiMetrics.CONVEYOR
	UiKit.plate(ci, panel, false)
	_rack(ci, panel)
	_rail(ci, panel, time)
	var growth := {}
	for pair in planner.shift_preview():
		growth[pair.x] = pair.y
	for slot in range(1, slots.size() + 1):
		var index := slot - 1
		var rect := UiMetrics.slot_rect(slot)
		rect.position.x += offsets[index]
		var selected := planner.slot == slot and not planner.flushing
		if selected:
			rect.position.y -= RAISE
		_card(ci, session, slots[index], rect, selected, slot, growth.get(slot, 0), time)
	if session.tutorial.permits_flush():
		for slot in FlushLabels.tab_slots(session.resolver().conveyor):
			_flush_tab(ci, planner, session.resolver().conveyor, slot)


## The rack a slot's card sits in: its card plus a margin.
static func bay_rect(slot: int) -> Rect2:
	return UiMetrics.slot_rect(slot).grow(2.0)


## Timber planks under the belt with a dark bay per slot, brass posts between the
## bays, brass bolts and a brass kick plate along the bottom.
static func _rack(ci: CanvasItem, panel: Rect2) -> void:
	var lintel := Rect2(panel.position.x, panel.position.y + RAIL_Y - 5.0, panel.size.x, 5)
	ci.draw_rect(lintel, TIMBER_LIGHT)
	ci.draw_rect(Rect2(lintel.position, Vector2(lintel.size.x, 1)), PixelAtlas.OUTLINE)
	ci.draw_rect(Rect2(lintel.position.x, lintel.position.y + 1, lintel.size.x, 1), TIMBER.lightened(0.35))
	ci.draw_rect(Rect2(lintel.position.x, lintel.end.y - 1, lintel.size.x, 1), TIMBER_DARK)
	for slot in range(0, 6):
		UiKit.rivet(ci, Vector2(slot * UiMetrics.SLOT_WIDTH + (3.0 if slot == 0 else 0.0) - (3.0 if slot == 5 else 0.0), lintel.position.y + 2.5))
	var floor_y := panel.position.y + RAIL_Y + 3.0
	var planks := Rect2(panel.position.x, floor_y, panel.size.x, panel.end.y - floor_y)
	ci.draw_rect(planks, TIMBER)
	var row := 0
	for y in range(int(planks.position.y) + 3, int(planks.end.y) - 4, 5):
		ci.draw_rect(Rect2(planks.position.x, y, planks.size.x, 1), Color(TIMBER_DARK, 0.7))
		for knot in 3:
			var x := planks.position.x + UiKit.noise(row * 7 + knot) * (planks.size.x - 6.0)
			ci.draw_rect(Rect2(floorf(x), y + 1, 4, 1), Color(TIMBER_LIGHT, 0.8))
		row += 1
	for slot in range(1, 6):
		var bay := bay_rect(slot)
		ci.draw_rect(bay.grow(1), PixelAtlas.OUTLINE)
		ci.draw_rect(bay, Color("#4a3322"))
		ci.draw_rect(Rect2(bay.position, Vector2(bay.size.x, 2)), Color(0, 0, 0, 0.55))
		ci.draw_rect(Rect2(bay.position.x, bay.end.y - 1, bay.size.x, 1), Color(TIMBER_LIGHT, 0.6))
	for slot in range(1, 6):
		var post_x := slot * UiMetrics.SLOT_WIDTH - 1.0
		var post := Rect2(post_x, planks.position.y, 2, planks.size.y - 3.0)
		ci.draw_rect(post, UiKit.BRASS_DARK)
		ci.draw_rect(Rect2(post.position, Vector2(1, post.size.y)), UiKit.BRASS_LIGHT)
		UiKit.rivet(ci, Vector2(post_x + 1.0, planks.position.y + 4.0))
		UiKit.rivet(ci, Vector2(post_x + 1.0, planks.end.y - 8.0))
	ci.draw_rect(Rect2(planks.position.x, planks.end.y - 3.0, planks.size.x, 3), UiKit.BRASS)
	ci.draw_rect(Rect2(planks.position.x, planks.end.y - 3.0, planks.size.x, 1), UiKit.BRASS_LIGHT)
	ci.draw_rect(Rect2(planks.position.x, planks.end.y - 1.0, planks.size.x, 1), UiKit.BRASS_DARK)


## The moving belt: slow ticks drift right along a rail.
static func _rail(ci: CanvasItem, panel: Rect2, time: float) -> void:
	var y := panel.position.y + RAIL_Y
	ci.draw_rect(Rect2(panel.position.x, y, panel.size.x, 3), UiKit.BRASS_DARK)
	var drift := fposmod(time * 14.0, 8.0)
	for i in range(-1, int(panel.size.x / 8.0) + 1):
		var x := panel.position.x + i * 8.0 + drift
		if x >= panel.position.x and x + 3 <= panel.end.x:
			ci.draw_rect(Rect2(x, y + 1, 3, 1), UiKit.BRASS_LIGHT)


static func _card(ci: CanvasItem, session: GameSession, card_id: String, rect: Rect2, selected: bool, slot: int, grows_to: int, time: float) -> void:
	var level := session.run.state.level_of(card_id)
	var body: Color = UiKit.CARD_COLOURS[card_id]
	var band := body.darkened(CardArt.BAND_DARKEN)
	if selected:
		ci.draw_rect(rect.grow(3), Color(UiKit.GOLD, 0.3))
	UiKit.parchment(ci, rect, UiKit.GOLD if level >= RunState.LEVEL_II else UiKit.BRASS_DARK)
	if selected:
		ci.draw_rect(rect.grow(1), UiKit.GOLD, false, 1.0)
	var header := Rect2(rect.position + Vector2(1, 1), Vector2(rect.size.x - 2, 12))
	ci.draw_rect(header, band)
	UiKit.text_in(ci, header, DisplayNames.card_label(card_id), 8, UiKit.INK)
	var art := Rect2(rect.position + Vector2(3, 15), Vector2(rect.size.x - 6, 32))
	ci.draw_rect(art, band.darkened(0.45))
	ci.draw_rect(art, UiKit.BRASS_DARK, false, 1.0)
	CardArt.paint(ci, card_id, art, body.lightened(0.45), time, selected)
	var strength := slot + (session.planner.batteries if selected else 0)
	UiKit.number_in(ci, Rect2(rect.position + Vector2(0, 49), Vector2(rect.size.x, 20)), "%d" % strength, 20, UiKit.PARCHMENT_INK)
	UiKit.text_in(ci, Rect2(rect.position + Vector2(0, 68), Vector2(rect.size.x, 10)), "POWER", 8, UiKit.PARCHMENT_INK)
	if level >= RunState.LEVEL_II:
		var tag := Rect2(rect.end.x - 15, rect.position.y + 2, 13, 10)
		ci.draw_rect(tag, UiKit.GOLD)
		ci.draw_rect(tag, UiKit.BRASS_SHADOW, false, 1.0)
		UiKit.number_in(ci, tag, "II", 8, UiKit.PARCHMENT_INK)
	if grows_to > 0:
		var chip := Rect2(rect.position + Vector2(6, 77), Vector2(rect.size.x - 12, 10))
		ci.draw_rect(chip, UiKit.BRASS_SHADOW)
		UiKit.number_in(ci, chip, "%d>%d" % [slot, grows_to], 9, UiKit.GOLD)


## One flush tab: gold for the Slot 5 battery flush, blue for the 3 and 4 cycles.
static func _flush_tab(ci: CanvasItem, planner: TurnPlanner, conveyor: ConveyorState, slot: int) -> void:
	var rect := UiMetrics.flush_tab_rect(slot)
	var active := planner.flushing and planner.slot == slot
	var battery := ConveyorState.earns_battery(slot)
	var fill := UiKit.BRASS_DARK if battery else UiKit.ACTIVE_FILL.darkened(0.2)
	if active:
		fill = UiKit.BRASS if battery else UiKit.ACTIVE_FILL
	UiKit.bevel(ci, rect, fill)
	ci.draw_rect(rect, UiKit.GOLD if battery else UiKit.GOOD, false, 1.0)
	UiKit.text_in(ci, rect, FlushLabels.for_slot(slot), 8, (UiKit.PARCHMENT_INK if active else UiKit.GOLD) if battery else UiKit.INK)
	if FlushLabels.battery_wasted(slot, conveyor):
		ci.draw_line(rect.position + Vector2(2, rect.size.y - 2), rect.end - Vector2(2, 2), Color(UiKit.WARN, 0.8), 1.0)
