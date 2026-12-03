class_name TutorialCampaign
extends RefCounted

## The scripted teaching levels, played in order on a first launch. Each is data over
## the normal rules: a hand-placed trench, a small level config and (for the first
## two) a short starting belt that grows towards the full five cards.
##
## 1  Belt     three cards, Propellers in Slot 3 (TutorialLevel)
## 2  Sonar    four cards: Sonar clicks onto Slot 4
## 3  Fork     full belt; the trench splits into a safe fast lane and a relic lane
## 4  Hazards  full belt; Brittle Coral in the way, a strength-2 Ocean Current
##
## Normal levels and generated trenches never use forks or strength-2 currents; the
## locked rules stay as they are for normal play.

const LEVEL_COUNT := 4

## Depth of the 2-dot tile the Sonar lesson points at.
const SONAR_TARGET_DEPTH := 3
## Depth of the strength-2 current in level 4.
const CURRENT_DEPTH := 6

const TITLES := {1: "Belt", 2: "Sonar", 3: "The Fork", 4: "Hazards"}

## Points inside each dot level's locked range.
const POINTS := {1: 3, 2: 5, 3: 8, 4: 13, 5: 20}

## Level 2 trench: sand, sand, 2-dot, sand, 1-dot, sand, 2-dot, sand, 3-dot.
const LEVEL_2 := "..2.1.2.3"
## Level 3 suffix after the fork.
const LEVEL_3_AFTER := ".2.34"
## Level 4 trench: ..c1.S2.3 (c coral, S strength-2 current down).
const LEVEL_4 := "..c1.S2.3"


static func title(level_number: int) -> String:
	return TITLES.get(level_number, "")


static func level(level_number: int) -> StratumConfig:
	match level_number:
		2:
			return StratumConfig.new(3, 12)
		3:
			return StratumConfig.new(3, 14)
		4:
			return StratumConfig.new(3, 10)
	return TutorialLevel.level()


## The belt for the first dive; empty means the normal five-card belt.
static func belt(level_number: int) -> Array[String]:
	match level_number:
		1:
			return ConveyorState.strings(ConveyorState.TUTORIAL_ORDER)
		2:
			return ConveyorState.strings(ConveyorState.TUTORIAL_ORDER_SONAR)
	return [] as Array[String]


static func trench(level_number: int) -> TrenchGraph:
	var graph := TrenchGraph.new()
	match level_number:
		2:
			_add_all(graph, LEVEL_2)
		3:
			graph.add_fork(_lane(".."), _lane("223"))
			_add_all(graph, LEVEL_3_AFTER)
		4:
			_add_all(graph, LEVEL_4)
		_:
			return TutorialLevel.trench()
	return graph


static func _add_all(graph: TrenchGraph, spec: String) -> void:
	for tile in _lane(spec):
		graph.add(tile)


## "." sand, "1".."5" mystery, "c" coral, "S" current down (legacy strength mark
## ignored; every current pushes 1, DECISIONS 0005).
static func _lane(spec: String) -> Array[TrenchTile]:
	var lane: Array[TrenchTile] = []
	for symbol in spec:
		match symbol:
			".":
				lane.append(TrenchTile.sand())
			"c":
				lane.append(TrenchTile.coral())
			"S":
				lane.append(TrenchTile.current(Direction.DOWN))
			_:
				var dots := int(symbol)
				lane.append(TrenchTile.mystery(Treasure.of_dots(dots, POINTS[dots])))
	return lane
