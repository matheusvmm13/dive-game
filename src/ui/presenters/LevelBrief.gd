class_name LevelBrief
extends RefCounted

## The nautical order slip shown at the start of a level, before dive one: only DEPTH,
## DIVES and QUOTA in large stamps. It reads for about a second, or until a tap, then
## slides up into the gauge. Turned off for demos and screenshot tours.

const READ_TIME := 1.0
const SLIDE_TIME := 0.3

var enabled: bool = true
var visible: bool = false
var depth: int = 0
var dives: int = 0
var quota: int = 0

var _age: float = 0.0
var _leaving: bool = false
var _leave_age: float = 0.0


func show_for(trench_depth: int, level: StratumConfig) -> void:
	if not enabled:
		return
	depth = trench_depth
	dives = level.dives
	quota = level.quota
	visible = true
	_age = 0.0
	_leaving = false
	_leave_age = 0.0


func tick(delta: float) -> void:
	if not visible:
		return
	if _leaving:
		_leave_age += delta
	else:
		_age += delta
		if _age >= READ_TIME:
			_leaving = true
			_leave_age = _age - READ_TIME
	if _leaving and _leave_age >= SLIDE_TIME:
		dismiss()


## A tap anywhere: starts the slide. Returns true when the brief took the tap.
func tap() -> bool:
	if not visible:
		return false
	if not _leaving:
		_leaving = true
		_leave_age = 0.0
	return true


func dismiss() -> void:
	visible = false
	_leaving = false
	_leave_age = 0.0


## 0 while it is being read, up to 1 as it yields to the gauge.
func slide() -> float:
	return clampf(_leave_age / SLIDE_TIME, 0.0, 1.0) if _leaving else 0.0


func blocks_input() -> bool:
	return visible
