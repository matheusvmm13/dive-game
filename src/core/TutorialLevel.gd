class_name TutorialLevel
extends RefCounted

## The scripted first level. Its only difference from a normal level is data: a
## hand-placed trench of sand and mystery tiles, three dives, a small quota, and a
## three-card first belt (Rebreather, Salvage, Propellers in Slot 3). After that
## first dive the run falls back to the full five-card belt (RunLoop clears
## `RunState.starting_belt`), so the locked rules for normal play are untouched.
##
## Dive 1 beats: Propellers in Slot 3 dive three tiles onto the 1-dot mystery;
## Propellers slide to Slot 1 and Salvage lands in Slot 3, which lifts it; the
## relic then costs extra oxygen on the way home.

const SEED := 0
const DIVES := 3
const QUOTA := 8

static func belt_cards() -> Array[String]:
	return ConveyorState.strings(ConveyorState.TUTORIAL_ORDER)

## Depth 1..8: sand, sand, 1-dot, sand, 2-dot, sand, 2-dot, 2-dot (GDD 5.10: only 1-2 dot relics).
const LAYOUT: Array[int] = [0, 0, 1, 0, 2, 0, 2, 2]
## Points inside each dot level's locked range.
const POINTS := {1: 3, 2: 5}


static func level() -> StratumConfig:
	return StratumConfig.new(DIVES, QUOTA)


static func trench() -> TrenchGraph:
	var graph := TrenchGraph.new()
	for dots in LAYOUT:
		if dots == 0:
			graph.add(TrenchTile.sand())
		else:
			graph.add(TrenchTile.mystery(Treasure.of_dots(dots, POINTS[dots])))
	return graph
