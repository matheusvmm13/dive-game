class_name UiMetrics
extends RefCounted

## Screen geometry on the 270x480 logical canvas (GDD §5) and the hit-testing
## that goes with it. Pure maths so taps can be tested without a scene.

const SIZE := Vector2i(270, 480)

const HUD := Rect2(0, 0, 270, 48)
const TRENCH := Rect2(0, 48, 270, 260)
const TRAY := Rect2(0, 308, 270, 52)
const CONVEYOR := Rect2(0, 360, 270, 120)

const ROW_HEIGHT := 16
const VISIBLE_ROWS := 16
const COLUMN_CENTRES: Array[float] = [67.0, 135.0, 203.0]
const TILE_SIZE := Vector2(52, 14)

const SLOT_WIDTH := 54.0

const BTN_GADGET := 0
const BTN_BATTERY := 1
const BTN_MODE := 2

const SHOP_UPGRADE := 0
const SHOP_GEAR := 1
const SHOP_NEXT := 2


static func slot_rect(slot: int) -> Rect2:
	return Rect2((slot - 1) * SLOT_WIDTH + 3, CONVEYOR.position.y + 28, 48, 88)


static func recycle_tab_rect(slot: int) -> Rect2:
	return Rect2((slot - 1) * SLOT_WIDTH + 8, CONVEYOR.position.y + 3, 38, 14)


static func slot_at(pos: Vector2) -> int:
	for slot in range(1, 6):
		if slot_rect(slot).has_point(pos):
			return slot
	return 0


## Slot 1 has no tab: recycling needs a card that is not already first.
static func recycle_tab_at(pos: Vector2) -> int:
	for slot in range(2, 6):
		if recycle_tab_rect(slot).has_point(pos):
			return slot
	return 0


static func tile_rect(row: int, column: int, first_row: int) -> Rect2:
	var top := TRENCH.position.y + (row - first_row) * ROW_HEIGHT + 1
	return Rect2(Vector2(COLUMN_CENTRES[column] - TILE_SIZE.x / 2.0, top), TILE_SIZE)


## (row, column) under a tap in the trench, or (-1, -1) outside it. Any x maps to
## the nearest column so thumbs have generous targets.
static func tile_at(pos: Vector2, first_row: int) -> Vector2i:
	if not TRENCH.has_point(pos):
		return Vector2i(-1, -1)
	var row := first_row + floori((pos.y - TRENCH.position.y) / ROW_HEIGHT)
	if row >= first_row + VISIBLE_ROWS:
		return Vector2i(-1, -1)
	var nearest := 0
	for column in COLUMN_CENTRES.size():
		if absf(pos.x - COLUMN_CENTRES[column]) < absf(pos.x - COLUMN_CENTRES[nearest]):
			nearest = column
	return Vector2i(row, nearest)


static func gadget_rect(index: int) -> Rect2:
	return Rect2(6 + index * 34, TRAY.position.y + 6, 30, 40)


static func battery_button_rect(spend: int) -> Rect2:
	return Rect2(168 + (spend - 1) * 50, TRAY.position.y + 6, 48, 18)


static func mode_button_rect() -> Rect2:
	return Rect2(168, TRAY.position.y + 28, 98, 18)


## (kind, index) of the tray button under a tap, or (-1, -1).
static func tray_hit(pos: Vector2) -> Vector2i:
	for i in 3:
		if gadget_rect(i).has_point(pos):
			return Vector2i(BTN_GADGET, i)
	for spend in [1, 2]:
		if battery_button_rect(spend).has_point(pos):
			return Vector2i(BTN_BATTERY, spend)
	if mode_button_rect().has_point(pos):
		return Vector2i(BTN_MODE, 0)
	return Vector2i(-1, -1)


static func confirm_rect() -> Rect2:
	return Rect2(60, TRAY.position.y - 46, 150, 24)


static func confirm_hit(pos: Vector2) -> bool:
	return confirm_rect().has_point(pos)


## Carried-loot bubbles along the bottom of the HUD (tap one to name it for a gadget).
static func loot_rect(index: int) -> Rect2:
	return Rect2(8 + index * 14, 37, 14, 10)


static func loot_at(pos: Vector2) -> int:
	for i in 12:
		if loot_rect(i).has_point(pos):
			return i
	return -1


# --- shop, result and gadget-offer screens ------------------------------------------------

static func shop_upgrade_rect(index: int) -> Rect2:
	return Rect2(10, 84 + index * 27, 250, 24)


static func shop_gear_rect(index: int) -> Rect2:
	return Rect2(10, 246 + index * 34, 250, 30)


static func shop_next_rect() -> Rect2:
	return Rect2(45, 432, 180, 32)


## (kind, index) of the shop control under a tap, or (-1, -1).
static func shop_hit(pos: Vector2) -> Vector2i:
	for i in 5:
		if shop_upgrade_rect(i).has_point(pos):
			return Vector2i(SHOP_UPGRADE, i)
	for i in 3:
		if shop_gear_rect(i).has_point(pos):
			return Vector2i(SHOP_GEAR, i)
	if shop_next_rect().has_point(pos):
		return Vector2i(SHOP_NEXT, 0)
	return Vector2i(-1, -1)


static func result_button_rect() -> Rect2:
	return Rect2(55, 380, 160, 34)


static func result_button_hit(pos: Vector2) -> bool:
	return result_button_rect().has_point(pos)


static func offer_option_rect(index: int) -> Rect2:
	return Rect2(25, 150 + index * 40, 220, 34)


static func offer_hand_rect(index: int) -> Rect2:
	return Rect2(25 + index * 74, 292, 70, 28)


static func offer_done_rect() -> Rect2:
	return Rect2(85, 336, 100, 30)


static func offer_option_at(pos: Vector2) -> int:
	for i in 3:
		if offer_option_rect(i).has_point(pos):
			return i
	return -1


static func offer_hand_at(pos: Vector2) -> int:
	for i in 3:
		if offer_hand_rect(i).has_point(pos):
			return i
	return -1


static func offer_done_hit(pos: Vector2) -> bool:
	return offer_done_rect().has_point(pos)
