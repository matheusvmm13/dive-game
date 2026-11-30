class_name OxygenAlert
extends RefCounted

## Low-oxygen feedback thresholds (GDD §0 and §5): the soundtrack thins at 8 or
## less; at 5 or less the screen edges pulse crimson and a heartbeat starts.

const NORMAL := 0
const LOW := 1
const CRITICAL := 2

const LOW_AT := 8
const CRITICAL_AT := 5


static func level(o2: int) -> int:
	if o2 <= CRITICAL_AT:
		return CRITICAL
	return LOW if o2 <= LOW_AT else NORMAL


## 0 above the critical line, then deepening to full strength at 1 oxygen.
static func vignette(o2: int) -> float:
	if o2 > CRITICAL_AT:
		return 0.0
	return clampf((CRITICAL_AT + 1 - o2) / 5.0, 0.2, 1.0)


static func heartbeat(o2: int) -> bool:
	return o2 > 0 and o2 <= CRITICAL_AT
