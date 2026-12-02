class_name ToolUnlocks
extends RefCounted

## A fresh profile starts with three Common tools. The other nine stay locked
## until an Archive Pick spends on them.

const STARTERS: Array[String] = [
	Tools.SPARE_TANK,
	Tools.REVERSE_GEAR,
	Tools.EMERGENCY_OVERCLOCK,
]


static func fresh() -> Array[String]:
	return STARTERS.duplicate()


static func locked(unlocked: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for id in Tools.ALL:
		if not unlocked.has(id):
			out.append(id)
	return out
