class_name HudModel
extends RefCounted

## Everything the heads-up display and trays show, read from the session.

## One backpack slot as drawn: a loose treasure, or the whole Ruin Stack.
class Bubble:
	var dots: int
	var count: int = 1
	var is_stack: bool = false
	## Position in `carried` of the treasure this bubble names when tapped.
	var carried_index: int


var depth: int
var dive: int
var dives: int
var archive_points: int
var quota: int
var o2: int
var max_o2: int
var drain: int
var power_cells: int
var max_power_cells: int
var tools: Array[String]
## Short tutorial belts without Slot 5 hide power_cell and tool UI until unlocked.
var show_power_cells: bool = true
var show_tools: bool = true
## Dot Level of each carried treasure, in backpack order.
var bubbles: Array[Bubble] = []
var backpack_used: int
var dives_left: int
var warning: int
var oxygen_level: int
var vignette: float
var background: Color
## Empty on a free level. A run stratum fills this from StratumTable.
var stratum_name: String = ""


static func from(session: GameSession) -> HudModel:
	var dive_state := session.resolver()
	var hud := HudModel.new()
	hud.depth = dive_state.depth
	hud.dive = session.run.state.dive_number
	hud.dives = session.run.state.level.dives
	hud.archive_points = session.run.state.archive_points
	hud.quota = session.run.state.level.quota
	hud.o2 = dive_state.o2
	hud.max_o2 = dive_state.max_o2()
	hud.drain = dive_state.next_turn_drain()
	hud.power_cells = dive_state.conveyor.power_cells
	hud.max_power_cells = dive_state.conveyor.max_power_cells
	hud.tools = session.run.state.hand.tools.duplicate()
	var full_belt := dive_state.conveyor.can_flush(ConveyorState.POWER_CELL_FLUSH_SLOT)
	hud.show_power_cells = full_belt or hud.power_cells > 0
	hud.show_tools = full_belt or not hud.tools.is_empty()
	var stack: Bubble = null
	for i in dive_state.carried.size():
		var treasure := dive_state.carried[i]
		if treasure.stacked and stack != null:
			stack.count += 1
			stack.dots = maxi(stack.dots, treasure.dots)
			continue
		var bubble := Bubble.new()
		bubble.dots = treasure.dots
		bubble.carried_index = i
		bubble.is_stack = treasure.stacked
		hud.bubbles.append(bubble)
		if treasure.stacked:
			stack = bubble
	hud.backpack_used = dive_state.backpack_slots_used()
	hud.dives_left = session.run.dives_left()
	hud.warning = TurnaroundWarning.level(dive_state)
	hud.oxygen_level = OxygenAlert.level(hud.o2)
	hud.vignette = OxygenAlert.vignette(hud.o2)
	hud.background = DepthPalette.background(hud.depth)
	if session.run.state.stratum_index >= 1:
		hud.stratum_name = session.run.state.level.stratum_name
	return hud


func depth_label() -> String:
	return "D:%d" % depth


func dive_label() -> String:
	return "DIVE %d/%d" % [dive, dives]


## "Shallows - 3 dives - quota 27", or empty when this is not a run stratum.
func stratum_line() -> String:
	if stratum_name.is_empty():
		return ""
	return "%s - %d dives - quota %d" % [stratum_name, dives, quota]


func score_label() -> String:
	return "%d/%d AP" % [archive_points, quota]


func o2_label() -> String:
	return "%d/%d O2 (-%d/t)" % [o2, max_o2, drain]


func backpack_label() -> String:
	return "PACK %d/%d" % [backpack_used, TurnResolver.BACKPACK_SLOTS]


func drain_label() -> String:
	return "-%d O2/TURN" % drain
