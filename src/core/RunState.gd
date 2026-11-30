class_name RunState
extends RefCounted

## Everything that survives between dives within one run.

const DIVES_PER_RUN := 3

var banked_points: int = 0
var dive_number: int = 0
var dive_active: bool = false
