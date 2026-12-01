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
var research_points: int
var quota: int
var o2: int
var max_o2: int
var drain: int
var batteries: int
var max_batteries: int
var gadgets: Array[String]
## Short tutorial belts without Slot 5 hide battery and gadget UI until unlocked.
var show_batteries: bool = true
var show_gadgets: bool = true
## Dot Level of each carried treasure, in backpack order.
var bubbles: Array[Bubble] = []
var backpack_used: int
var dives_left: int
var warning: int
var oxygen_level: int
var vignette: float
## Strength of the red playfield-edge pulse (0 above six oxygen).
var edge_pulse: float
var background: Color


static func from(session: GameSession) -> HudModel:
	var dive_state := session.resolver()
	var hud := HudModel.new()
	hud.depth = dive_state.depth
	hud.dive = session.run.state.dive_number
	hud.dives = session.run.state.level.dives
	hud.research_points = session.run.state.research_points
	hud.quota = session.run.state.level.quota
	hud.o2 = dive_state.o2
	hud.max_o2 = dive_state.max_o2()
	hud.drain = dive_state.next_turn_drain()
	hud.batteries = dive_state.conveyor.batteries
	hud.max_batteries = dive_state.conveyor.max_batteries
	hud.gadgets = session.run.state.hand.gadgets.duplicate()
	var full_belt := dive_state.conveyor.can_flush(ConveyorState.BATTERY_FLUSH_SLOT)
	hud.show_batteries = full_belt or hud.batteries > 0
	hud.show_gadgets = full_belt or not hud.gadgets.is_empty()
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
	hud.edge_pulse = OxygenAlert.edge_pulse(hud.o2)
	hud.background = DepthPalette.background(hud.depth)
	return hud


func depth_label() -> String:
	return "D:%d" % depth


func dive_label() -> String:
	return "DIVE %d/%d" % [dive, dives]


func score_label() -> String:
	return "%d/%d RP" % [research_points, quota]


func o2_label() -> String:
	return "%d/%d O2 (-%d/t)" % [o2, max_o2, drain]


func backpack_label() -> String:
	return "PACK %d/%d" % [backpack_used, TurnResolver.BACKPACK_SLOTS]


func drain_label() -> String:
	return "-%d O2/TURN" % drain
