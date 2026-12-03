class_name ToolUnlocks
extends RefCounted

## A fresh profile starts with three Common tools. The other nine stay locked
## until an Archive Pick spends on them.

const STARTERS: Array[StringName] = [
	Tools.SPARE_TANK,
	Tools.REVERSE_GEAR,
	Tools.EMERGENCY_OVERCLOCK,
]


static func fresh() -> Array[String]:
	return _strings(STARTERS)


## One locked tool, for the next run. An unknown or already unlocked id is unchanged.
static func grant(unlocked: Array[String], tool_id: String) -> Array[String]:
	var next := unlocked.duplicate()
	var name := StringName(tool_id)
	if name == &"" or next.has(tool_id) or not Tools.ALL.has(name):
		return next
	next.append(String(name))
	return next


static func locked(unlocked: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for id in Tools.ALL:
		if not unlocked.has(String(id)):
			out.append(String(id))
	return out


static func _strings(ids: Array[StringName]) -> Array[String]:
	var out: Array[String] = []
	for id in ids:
		out.append(String(id))
	return out
