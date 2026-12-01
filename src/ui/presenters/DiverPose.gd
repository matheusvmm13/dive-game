class_name DiverPose
extends RefCounted

## Which pack animation the diver wears: kicking hard while the dive tween carries it
## between rows, hurt for a moment after a refused move or a blackout, else a lazy swim.
## Pure presentation, read from the animated row only.

const SWIM := "swim"
const FAST := "fast"
const HURT := "hurt"
const HURT_TIME := 0.45
const MOVING_EPSILON := 0.02


static func pick(diver_row: float, hurt_left: float) -> String:
	if hurt_left > 0.0:
		return HURT
	if absf(diver_row - roundf(diver_row)) > MOVING_EPSILON:
		return FAST
	return SWIM
