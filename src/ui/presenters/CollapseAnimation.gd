class_name CollapseAnimation
extends RefCounted

## The between-dives collapse as a function of time: Empty Sand fades out first,
## then the deeper tiles slide up into the gaps. Scene-free, so the timing and the
## end state can be tested; the trench painter just draws the frames.

const DURATION := 2.4
## Share of the animation spent fading the sand before anything moves.
const FADE_SHARE := 0.4


class Frame:
	var tile: TrenchTile
	var from_depth: int
	## Fractional row the tile is drawn at.
	var row: float
	var alpha: float


static func progress_at(seconds: float) -> float:
	return clampf(seconds / DURATION, 0.0, 1.0)


static func is_finished(seconds: float) -> bool:
	return seconds >= DURATION


static func frames(plan: CollapsePlan, progress: float) -> Array[Frame]:
	var t := clampf(progress, 0.0, 1.0)
	var fade := clampf(t / FADE_SHARE, 0.0, 1.0)
	var slide := clampf((t - FADE_SHARE) / (1.0 - FADE_SHARE), 0.0, 1.0)
	var eased := slide * slide * (3.0 - 2.0 * slide)
	var found: Array[Frame] = []
	for entry in plan.entries:
		var frame := Frame.new()
		frame.tile = entry.tile
		frame.from_depth = entry.from_depth
		if entry.vanishes():
			frame.row = float(entry.from_depth)
			frame.alpha = 1.0 - fade
		else:
			frame.row = lerpf(float(entry.from_depth), float(entry.to_depth), eased)
			frame.alpha = 1.0
		found.append(frame)
	return found
