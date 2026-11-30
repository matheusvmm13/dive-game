class_name HudModel
extends RefCounted

## Everything the heads-up display and trays show, read from the session.

var depth: int
var dive: int
var dives: int
var banked: int
var quota: int
var o2: int
var max_o2: int
var drain: int
var batteries: int
var gadgets: Array[String]
var carried_tiers: Array[int] = []
var oxygen_level: int
var vignette: float
var background: Color


static func from(session: GameSession) -> HudModel:
	var dive_state := session.resolver()
	var hud := HudModel.new()
	hud.depth = dive_state.depth
	hud.dive = session.run.state.dive_number
	hud.dives = RunState.DIVES_PER_RUN
	hud.banked = session.run.state.banked_points
	hud.quota = Quota.BRONZE_MIN
	hud.o2 = dive_state.o2
	hud.max_o2 = dive_state.max_o2()
	hud.drain = dive_state.pending_drain()
	hud.batteries = dive_state.conveyor.batteries
	hud.gadgets = session.run.state.hand.gadgets.duplicate()
	for treasure in dive_state.carried:
		hud.carried_tiers.append(treasure.tier)
	hud.oxygen_level = OxygenAlert.level(hud.o2)
	hud.vignette = OxygenAlert.vignette(hud.o2)
	hud.background = DepthPalette.background(hud.depth)
	return hud


func depth_label() -> String:
	return "D:%d" % depth


func dive_label() -> String:
	return "DIVE %d/%d" % [dive, dives]


func score_label() -> String:
	return "★ %d/%d" % [banked, quota]


func o2_label() -> String:
	return "%d O2 (-%d/t)" % [o2, drain]


func battery_label() -> String:
	return "⚡".repeat(batteries) + "○".repeat(ConveyorState.MAX_BATTERIES - batteries)
