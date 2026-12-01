class_name LedgerSnap
extends RefCounted

## The slam when a Salvage Press Confirm banks points (snap timing A: the ghost only
## becomes gold at Confirm). The gold jumps from the old total to the new one with a
## flash and a light screen shake; a QUOTA MET stamp lands after it, and only when that
## Confirm crossed the quota. `frame(age)` is a pure function of the seconds since the
## snap began, so screens only count time and the animation is testable.

const SLAM_TIME := 0.25
const FLASH_TIME := 0.45
const SHAKE_TIME := 0.3
const STAMP_TIME := 0.2
const SHAKE_PIXELS := 2.0
## After this long a snap is over and the screen just shows the banked gold.
const ACTIVE_TIME := maxf(FLASH_TIME, SLAM_TIME + STAMP_TIME)


class Frame:
	## The gold to draw, between the old and new totals.
	var points: float
	var flash: float
	var shake: Vector2
	## 0 to 1: how far the QUOTA MET stamp has landed.
	var stamp: float
	## True while the slam is still playing; an idle frame must not override the gold.
	var active: bool


var from_points: int = 0
var to_points: int = 0
var crossed: bool = false
## Bumped by every begin and reset, so a screen knows when to restart its clock.
var serial: int = 0


func begin(from: int, to: int, crossed_quota: bool) -> void:
	from_points = from
	to_points = to
	crossed = crossed_quota
	serial += 1


## A still snap at `points` (a new level).
func reset(points: int = 0) -> void:
	begin(points, points, false)


func frame(age: float) -> Frame:
	var result := Frame.new()
	var moving := to_points != from_points
	var rise := clampf(age / SLAM_TIME, 0.0, 1.0)
	result.points = lerpf(from_points, to_points, 1.0 - pow(1.0 - rise, 3.0))
	result.flash = (1.0 - clampf(age / FLASH_TIME, 0.0, 1.0)) * 0.8 if moving else 0.0
	result.shake = _shake(age) if moving else Vector2.ZERO
	result.stamp = clampf((age - SLAM_TIME) / STAMP_TIME, 0.0, 1.0) if crossed else 0.0
	result.active = moving and age < ACTIVE_TIME
	return result


static func _shake(age: float) -> Vector2:
	if age >= SHAKE_TIME:
		return Vector2.ZERO
	var fade := 1.0 - age / SHAKE_TIME
	return Vector2(sin(age * 90.0), cos(age * 70.0)) * SHAKE_PIXELS * fade
