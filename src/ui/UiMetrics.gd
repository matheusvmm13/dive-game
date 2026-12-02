class_name UiMetrics
extends RefCounted

## Screen geometry on the 270x480 logical canvas and the hit-testing that goes
## with it. Pure maths so taps can be tested without a scene.

const SIZE := Vector2i(270, 480)

const HUD := Rect2(0, 0, 270, 48)
const TRENCH := Rect2(0, 48, 270, 260)
const TRAY := Rect2(0, 308, 270, 52)
const CONVEYOR := Rect2(0, 360, 270, 120)

const ROW_HEIGHT := 16
const VISIBLE_ROWS := 16
const COLUMN_X := 142.0
const TILE_SIZE := Vector2(196, 14)
const LANE_SIZE := Vector2(96, 14)
const LANE_GAP := 4.0
const DIVER_X := 24.0

const SLOT_WIDTH := 54.0

const BTN_GADGET := 0
const BTN_POWER_CELL := 1
const BTN_MODE := 2

const MAX_GADGET_BUTTONS := 3
const MAX_POWER_CELL_BUTTONS := 3
const BACKPACK_BUBBLES := 3


static func slot_rect(slot: int) -> Rect2:
	return Rect2((slot - 1) * SLOT_WIDTH + 3, CONVEYOR.position.y + 28, 48, 88)


## Slots 3-5 can flush, so each has a tab over its card. Slots 1-2 have none; that
## stretch of the rail holds CONFIRM and cancel.
static func flush_tab_rect(slot: int = ConveyorState.POWER_CELL_FLUSH_SLOT) -> Rect2:
	return Rect2((slot - 1) * SLOT_WIDTH + 5, CONVEYOR.position.y + 3, 44, 16)


## The flush slot (3-5) whose tab is under `pos`, or 0.
static func flush_tab_at(pos: Vector2) -> int:
	for slot in range(ConveyorState.FIRST_FLUSH_SLOT, ConveyorState.POWER_CELL_FLUSH_SLOT + 1):
		if flush_tab_rect(slot).has_point(pos):
			return slot
	return 0


static func slot_at(pos: Vector2) -> int:
	for slot in range(1, 6):
		if slot_rect(slot).has_point(pos):
			return slot
	return 0


static func flush_tab_hit(pos: Vector2) -> bool:
	return flush_tab_at(pos) > 0


static func tile_rect(row: float, first_row: int, column: int = TrenchLayout.CENTRE) -> Rect2:
	var top := TRENCH.position.y + (row - first_row) * ROW_HEIGHT + 1
	match column:
		TrenchLayout.LEFT:
			return Rect2(COLUMN_X - LANE_GAP / 2.0 - LANE_SIZE.x, top, LANE_SIZE.x, LANE_SIZE.y)
		TrenchLayout.RIGHT:
			return Rect2(COLUMN_X + LANE_GAP / 2.0, top, LANE_SIZE.x, LANE_SIZE.y)
	return Rect2(Vector2(COLUMN_X - TILE_SIZE.x / 2.0, top), TILE_SIZE)


## Which lane a tap on a fork row means: left or right of the centre line.
static func column_at(pos: Vector2) -> int:
	return TrenchLayout.LEFT if pos.x < COLUMN_X else TrenchLayout.RIGHT


## Both lanes of a fork that starts at `start_row` and spans `rows` rows.
static func fork_rect(start_row: int, rows: int, first_row: int) -> Rect2:
	var top := tile_rect(start_row, first_row, TrenchLayout.LEFT)
	var bottom := tile_rect(start_row + rows - 1, first_row, TrenchLayout.RIGHT)
	return top.merge(bottom).grow(3)


## Row under a tap in the trench (0 is the submarine), or -1 outside it.
static func row_at(pos: Vector2, first_row: int) -> int:
	if not TRENCH.has_point(pos):
		return -1
	var row := first_row + floori((pos.y - TRENCH.position.y) / ROW_HEIGHT)
	return row if row < first_row + VISIBLE_ROWS else -1


static func gadget_rect(index: int) -> Rect2:
	return Rect2(6 + index * 34, TRAY.position.y + 13, 30, 35)


static func power_cell_button_rect(spend: int) -> Rect2:
	return Rect2(114 + (spend - 1) * 50, TRAY.position.y + 6, 46, 18)


static func mode_button_rect() -> Rect2:
	return Rect2(114, TRAY.position.y + 28, 150, 18)


## (kind, index) of the tray button under a tap, or (-1, -1).
static func tray_hit(pos: Vector2) -> Vector2i:
	for i in MAX_GADGET_BUTTONS:
		if gadget_rect(i).has_point(pos):
			return Vector2i(BTN_GADGET, i)
	for spend in range(1, MAX_POWER_CELL_BUTTONS + 1):
		if power_cell_button_rect(spend).has_point(pos):
			return Vector2i(BTN_POWER_CELL, spend)
	if mode_button_rect().has_point(pos):
		return Vector2i(BTN_MODE, 0)
	return Vector2i(-1, -1)


## CONFIRM and cancel sit on the conveyor's rail over Slots 1-2, in the thumb zone, so
## they never cover the bottom rows of the trench (the richest relics live there).
static func confirm_rect() -> Rect2:
	return Rect2(6, CONVEYOR.position.y + 3, 66, 16)


## Drops the selection and any previewed tile.
static func cancel_rect() -> Rect2:
	return Rect2(confirm_rect().end.x + 4, confirm_rect().position.y, 30, 16)


static func cancel_hit(pos: Vector2) -> bool:
	return cancel_rect().has_point(pos)


static func confirm_hit(pos: Vector2) -> bool:
	return confirm_rect().has_point(pos)


## Backpack slot bubbles along the bottom of the HUD (tap one to name its treasure
## for a gadget or a Salvage drop).
static func loot_rect(index: int) -> Rect2:
	return Rect2(8 + index * 18, 36, 16, 11)


static func loot_at(pos: Vector2) -> int:
	for i in BACKPACK_BUBBLES:
		if loot_rect(i).has_point(pos):
			return i
	return -1


# --- tutorial overlay ---------------------------------------------------------------

## The coaching prompt floats in the empty water under a short trench, above the
## CONFIRM banner. Tapping it dismisses it; SKIP ends the tutorial.
const PROMPT := Rect2(10, 210, 250, 50)
const PROMPT_SKIP := Rect2(214, 244, 42, 13)


static func prompt_hit(pos: Vector2) -> bool:
	return PROMPT.has_point(pos)


static func prompt_skip_hit(pos: Vector2) -> bool:
	return PROMPT_SKIP.has_point(pos)


## Contextual hazard tooltip: in the water under a short trench, above CONFIRM.
const TOOLTIP := Rect2(10, 224, 250, 36)

## The three gadget slots as one spotlight.
static func gadget_tray_rect() -> Rect2:
	return gadget_rect(0).merge(gadget_rect(MAX_GADGET_BUTTONS - 1)).grow(3)


## The oxygen gauge in the HUD.
static func o2_bar_rect() -> Rect2:
	return Rect2(6, 17, 258, 14)


## A conveyor card plus the lift it gets when selected, with a little margin.
static func spotlight_slot_rect(slot: int) -> Rect2:
	var rect := slot_rect(slot).grow(3)
	rect.position.y -= 8
	rect.size.y += 8
	return rect


static func submarine_rect(first_row: int) -> Rect2:
	var centre := tile_rect(0, first_row).get_center()
	return Rect2(centre - Vector2(34, 12), Vector2(68, 24))


# --- intermission, result, workbench and gadget-offer screens -----------------------

static func continue_rect() -> Rect2:
	return Rect2(45, 432, 180, 32)


static func continue_hit(pos: Vector2) -> bool:
	return continue_rect().has_point(pos)


## The end-of-level buttons: one centred, or RETRY above NEW LEVEL.
static func result_button_rect(index: int = 0, count: int = 1) -> Rect2:
	if count < 2:
		return Rect2(55, 380, 160, 34)
	return Rect2(55, 352 + index * 42, 160, 34)


static func result_button_at(pos: Vector2, count: int = 1) -> int:
	for i in count:
		if result_button_rect(i, count).has_point(pos):
			return i
	return -1


static func result_button_hit(pos: Vector2) -> bool:
	return result_button_at(pos, 1) >= 0


## Salvage Press: relic rows fill the band under the Archive Point bar, each with a
## BANK and a MELT button; the focused relic's three-option tray sits under them and
## CONFIRM is the same big button as the intermission's.
const BENCH_ROWS_TOP := 100.0
const BENCH_ROWS_HEIGHT := 196.0
const BENCH_MIN_ROW := 14.0
const BENCH_MAX_ROW := 26.0
const BENCH_TRAY_TOP := 310.0
const BENCH_TRAY_OPTIONS := 3


static func bench_row_height(count: int) -> float:
	return clampf(floorf(BENCH_ROWS_HEIGHT / maxi(count, 1)), BENCH_MIN_ROW, BENCH_MAX_ROW)


static func bench_row_rect(index: int, count: int) -> Rect2:
	var height := bench_row_height(count)
	return Rect2(10, BENCH_ROWS_TOP + index * height, 250, height - 2.0)


static func bench_bank_rect(index: int, count: int) -> Rect2:
	var row := bench_row_rect(index, count)
	return Rect2(row.position.x + 112.0, row.position.y, 66, row.size.y)


static func bench_melt_rect(index: int, count: int) -> Rect2:
	var row := bench_row_rect(index, count)
	return Rect2(row.position.x + 182.0, row.position.y, 68, row.size.y)


static func bench_bank_all_rect() -> Rect2:
	return Rect2(190, 78, 70, 14)


static func bench_tray_rect(option: int) -> Rect2:
	return Rect2(10, BENCH_TRAY_TOP + option * 36.0, 250, 33)


static func bench_confirm_rect() -> Rect2:
	return continue_rect()


static func bench_bank_at(pos: Vector2, count: int) -> int:
	for i in count:
		if bench_bank_rect(i, count).has_point(pos):
			return i
	return -1


static func bench_melt_at(pos: Vector2, count: int) -> int:
	for i in count:
		if bench_melt_rect(i, count).has_point(pos):
			return i
	return -1


static func bench_row_at(pos: Vector2, count: int) -> int:
	for i in count:
		if bench_row_rect(i, count).has_point(pos):
			return i
	return -1


static func bench_tray_at(pos: Vector2) -> int:
	for i in BENCH_TRAY_OPTIONS:
		if bench_tray_rect(i).has_point(pos):
			return i
	return -1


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
