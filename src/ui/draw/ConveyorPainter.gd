class_name ConveyorPainter
extends RefCounted

## The action conveyor in the bottom quarter, as big tactile cards in a pack-tinted rack.
## Each card has a header band in its own pack accent, a drawn icon, and its power (= its
## slot) as the one big figure; the selected card lifts and glows, and the cards that will
## slide right show the strength they grow into. On a mouse and keyboard each card also
## wears a keycap with its 1-5 key. The belt runs along a rail between stone posts.

const RAIL_Y := 24.0
const PLANK_ALPHA := 0.55


static func paint(ci: CanvasItem, session: GameSession, slots: Array[String], offsets: Array[float], time: float, keycaps: bool = false) -> void:
	var planner := session.planner
	var panel := UiMetrics.CONVEYOR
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
			rect.position.y -= UiMetrics.CARD_LIFT
		_card(ci, session, slots[index], rect, selected, slot, growth.get(slot, 0), time, keycaps)
	if session.tutorial.permits_flush():
		for slot in FlushLabels.tab_slots(session.resolver().conveyor):
			_flush_tab(ci, planner, session.resolver().conveyor, slot)


## The header band colour of a card: its accent, darkened until white text reads on it.
static func band_colour(card_id: String) -> Color:
	return PackPalette.CARD_ACCENTS[card_id].darkened(PackPalette.BAND_DARKEN)


## The rack a slot's card sits in: its card plus a margin.
static func bay_rect(slot: int) -> Rect2:
	return UiMetrics.slot_rect(slot).grow(2.0)


## Dark pack stone under the belt with a bay per slot, stone posts between the bays and a
## pack-blue kick plate along the bottom.
static func _rack(ci: CanvasItem, panel: Rect2) -> void:
	ChromeKit.plate(ci, panel)
	var floor_y := panel.position.y + RAIL_Y + 3.0
	var planks := Rect2(panel.position.x, floor_y, panel.size.x, panel.end.y - floor_y)
	ci.draw_rect(planks, PackPalette.ROCK_DARK)
	var rock := PackArt.cell("tiles", 2, 2)
	if rock != null:
		var x := planks.position.x
		while x < planks.end.x:
			AtmospherePainter.blit_region(ci, rock.atlas, rock.region, Vector2(x, planks.position.y), planks, Color(1, 1, 1, PLANK_ALPHA * 0.5))
			x += rock.region.size.x
	for slot in range(1, 6):
		var bay := bay_rect(slot)
		ci.draw_rect(bay.grow(1), PackPalette.ABYSS)
		ci.draw_rect(bay, PackPalette.DEEP.darkened(0.35))
		ci.draw_rect(Rect2(bay.position, Vector2(bay.size.x, 2)), Color(0, 0, 0, 0.5))
	for slot in range(1, 6):
		var post_x := slot * UiMetrics.SLOT_WIDTH - 1.0
		var post := Rect2(post_x, planks.position.y, 2, planks.size.y - 3.0)
		ci.draw_rect(post, PackPalette.WATER)
		ci.draw_rect(Rect2(post.position, Vector2(1, post.size.y)), PackPalette.SHINE)
	ci.draw_rect(Rect2(planks.position.x, planks.end.y - 3.0, planks.size.x, 3), PackPalette.WATER)
	ci.draw_rect(Rect2(planks.position.x, planks.end.y - 3.0, planks.size.x, 1), PackPalette.SHINE)


## The moving belt: slow ticks drift right along a rail.
static func _rail(ci: CanvasItem, panel: Rect2, time: float) -> void:
	var y := panel.position.y + RAIL_Y
	ci.draw_rect(Rect2(panel.position.x, y, panel.size.x, 3), PackPalette.DEEP)
	var drift := fposmod(time * 14.0, 8.0)
	for i in range(-1, int(panel.size.x / 8.0) + 1):
		var x := panel.position.x + i * 8.0 + drift
		if x >= panel.position.x and x + 3 <= panel.end.x:
			ci.draw_rect(Rect2(x, y + 1, 3, 1), PackPalette.FOAM)


static func _card(ci: CanvasItem, session: GameSession, card_id: String, rect: Rect2, selected: bool, slot: int, grows_to: int, time: float, keycaps: bool) -> void:
	var level := session.run.state.level_of(card_id)
	var accent: Color = PackPalette.CARD_ACCENTS[card_id]
	if selected:
		ci.draw_rect(rect.grow(3), Color(PackPalette.FOAM, 0.35))
	ci.draw_rect(rect.grow(1), PackPalette.ABYSS)
	ci.draw_rect(rect, PackPalette.DEEP)
	ci.draw_rect(Rect2(rect.position + Vector2(1, 1), Vector2(rect.size.x - 2, 1)), Color(PackPalette.SHINE, 0.35))
	ci.draw_rect(rect, PackPalette.GOLD if level >= RunState.LEVEL_II else (PackPalette.FOAM if selected else accent), false, 1.0)
	var header := Rect2(rect.position + Vector2(1, 1), Vector2(rect.size.x - 2, 12))
	ci.draw_rect(header, band_colour(card_id))
	UiKit.text_in(ci, header, DisplayNames.card_label(card_id), 8, PackPalette.WHITE)
	var art := Rect2(rect.position + Vector2(3, 15), Vector2(rect.size.x - 6, 38))
	ci.draw_rect(art, PackPalette.ABYSS)
	ci.draw_rect(art, Color(accent, 0.6), false, 1.0)
	CardArt.paint(ci, card_id, art, accent.lightened(0.3), time, selected)
	if keycaps:
		ChromeKit.keycap(ci, Rect2(art.position + Vector2(2, 2), Vector2(11, 11)), "%d" % slot)
	var strength := slot + (session.planner.batteries if selected else 0)
	UiKit.number_outlined(ci, Vector2(rect.position.x + (rect.size.x - UiKit.number_width("%d" % strength, 22)) / 2.0, rect.position.y + 76.0), "%d" % strength, 22, PackPalette.WHITE, PackPalette.ABYSS)
	if level >= RunState.LEVEL_II:
		var tag := Rect2(rect.end.x - 15, rect.position.y + 2, 13, 10)
		ci.draw_rect(tag, PackPalette.GOLD)
		UiKit.number_in(ci, tag, "II", 8, PackPalette.ABYSS)
	if grows_to > 0:
		var chip := Rect2(rect.position + Vector2(3, 77), Vector2(rect.size.x - 6, 9))
		ci.draw_rect(Rect2(chip.position.x, chip.position.y, 14, chip.size.y), PackPalette.ABYSS)
		ci.draw_rect(Rect2(chip.end.x - 18, chip.position.y, 18, chip.size.y), Color(PackPalette.ABYSS, 0.9))
		UiKit.number(ci, Vector2(chip.position.x + 1, chip.end.y - 1), "%d>" % slot, 8, PackPalette.FOAM)
		UiKit.number(ci, Vector2(chip.end.x - 17, chip.end.y - 1), "%d" % grows_to, 8, PackPalette.GOLD)


## One flush tab: gold for the Slot 5 battery flush, blue for the 3 and 4 cycles.
static func _flush_tab(ci: CanvasItem, planner: TurnPlanner, conveyor: ConveyorState, slot: int) -> void:
	var rect := UiMetrics.flush_tab_rect(slot)
	var active := planner.flushing and planner.slot == slot
	var battery := ConveyorState.earns_battery(slot)
	ChromeKit.button(ci, rect, true, active)
	ci.draw_rect(rect, PackPalette.GOLD if battery else PackPalette.ACCENT, false, 1.0)
	UiKit.text_in(ci, rect, FlushLabels.for_slot(slot), 8, PackPalette.GOLD if battery and not active else PackPalette.WHITE)
	if FlushLabels.battery_wasted(slot, conveyor):
		ci.draw_line(rect.position + Vector2(2, rect.size.y - 2), rect.end - Vector2(2, 2), Color(PackPalette.DANGER, 0.9), 1.0)
