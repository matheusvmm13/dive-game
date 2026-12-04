class_name MotionSetting
extends RefCounted

## The Settings toggles as the scenes read them. `Shell` sets them from the profile.
## Motion off: fish stop, ledges stop glittering, the character moves in one step, no particles,
## no shakes (ART_BIBLE 5 and 12). Shake off removes only the shakes.

static var enabled: bool = true
static var shake_enabled: bool = true


static func shakes() -> bool:
	return enabled and shake_enabled
