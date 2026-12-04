class_name LightSteps
extends RefCounted

## The two light overlays of ART_BIBLE 4.6 as plain numbers. Depth dims the far and mid layers
## in 3 steps (a third of the trench each); low air grows a dither frame in from the screen
## edge: none above half, 1 step at half, 2 at 5 or less, 3 on the turn before a blackout.

const HALF_AT_FACTOR := 2
const CRITICAL_AT := 5


static func dim_step(depth: int, length: int) -> int:
	if length <= 0:
		return 1
	var share := clampf(float(depth) / length, 0.0, 0.999)
	return 1 + int(share * 3.0)


static func tunnel_step(o2: int, max_o2: int, drain: int) -> int:
	if o2 <= 0 or o2 - drain <= 0:
		return 3 if o2 > 0 else 0
	if o2 <= CRITICAL_AT:
		return 2
	if o2 * HALF_AT_FACTOR <= max_o2:
		return 1
	return 0
