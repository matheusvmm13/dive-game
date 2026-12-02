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


## One locked tool, for the next run. An unknown or already unlocked id is unchanged.
static func grant(unlocked: Array[String], tool_id: String) -> Array[String]:
	var next := unlocked.duplicate()
	if tool_id.is_empty() or next.has(tool_id) or not Tools.ALL.has(tool_id):
		return next
	next.append(tool_id)
	return next


static func locked(unlocked: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for id in Tools.ALL:
		if not unlocked.has(id):
			out.append(id)
	return out
