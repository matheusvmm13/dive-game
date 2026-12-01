class_name OxygenAlert
extends RefCounted

## Low-oxygen feedback thresholds (GDD §0 and §5): the soundtrack thins at 8 or
## less; at 5 or less the screen edges pulse crimson and a heartbeat starts.

const NORMAL := 0
const LOW := 1
const CRITICAL := 2

const LOW_AT := 8
const CRITICAL_AT := 5
## The soft red playfield-edge pulse starts one breath earlier than the vignette.
const EDGE_PULSE_AT := 6


static func level(o2: int) -> int:
	if o2 <= CRITICAL_AT:
		return CRITICAL
	return LOW if o2 <= LOW_AT else NORMAL


## 0 above the critical line, then deepening to full strength at 1 oxygen.
static func vignette(o2: int) -> float:
	if o2 > CRITICAL_AT:
		return 0.0
	return clampf((CRITICAL_AT + 1 - o2) / 5.0, 0.2, 1.0)


## 0 above six oxygen, then 0.5 at six rising to 1 at one and below: how hard the
## playfield edges pulse red. Additive to the vignette and the banners.
static func edge_pulse(o2: int) -> float:
	if o2 > EDGE_PULSE_AT:
		return 0.0
	return clampf(0.5 + (EDGE_PULSE_AT - maxi(o2, 1)) * 0.1, 0.5, 1.0)


static func heartbeat(o2: int) -> bool:
	return o2 > 0 and o2 <= CRITICAL_AT
