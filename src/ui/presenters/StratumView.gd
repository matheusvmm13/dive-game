class_name StratumView
extends RefCounted

## Which art a stratum or a screen uses. A presenter: it reads `assets/data/strata`
## and the backdrop files, and holds no state.

const _IDS: Array[StringName] = [&"shallows", &"streets", &"tunnels", &"foundations", &"vault"]

const _LAYERS := {
	&"shallows": {
		"far": "res://assets/sprites/backdrops/backdrop_shallows_far_256x192.png",
		"mid": "res://assets/sprites/backdrops/backdrop_shallows_mid_256x192.png",
	},
	&"streets": {
		"far": "res://assets/sprites/backdrops/backdrop_streets_far_288x256.png",
		"mid": "res://assets/sprites/backdrops/backdrop_streets_mid_960x512.png",
	},
	&"tunnels": {
		"far": "res://assets/sprites/backdrops/backdrop_tunnels_far_304x240.png",
		"mid": "res://assets/sprites/backdrops/backdrop_tunnels_mid_352x240.png",
	},
	&"foundations": {
		"far": "res://assets/sprites/backdrops/backdrop_foundations_far_352x240.png",
		"mid": "res://assets/sprites/backdrops/backdrop_foundations_mid_368x240.png",
	},
	&"vault": {
		"far": "res://assets/sprites/backdrops/backdrop_vault_far_960x512.png",
		"mid": "res://assets/sprites/backdrops/backdrop_vault_mid_288x256.png",
	},
}

const _ROOMS := {
	&"bench": "res://assets/sprites/backdrops/room_bench_1280x720.png",
	&"codex": "res://assets/sprites/backdrops/room_cabinet_1280x720.png",
	&"stratum_result": "res://assets/sprites/backdrops/room_log_1280x720.png",
	&"run_end": "res://assets/sprites/backdrops/room_log_1280x720.png",
}


static func ids() -> Array[StringName]:
	return _IDS.duplicate()


## "Shallows" or "shallows" gives &"shallows". An unknown name gives &"".
static func id_from_name(display_name: String) -> StringName:
	var id := StringName(display_name.strip_edges().to_lower())
	return id if _LAYERS.has(id) else &""


static func definition(id: StringName) -> StratumDef:
	if not _LAYERS.has(id):
		return null
	return load("res://assets/data/strata/%s.tres" % id) as StratumDef


## The 5 colours of the stratum ramp, dark to light.
static func ramp(id: StringName) -> PackedColorArray:
	var def := definition(id)
	return def.palette if def != null else PackedColorArray()


## `far`, `mid`, `silhouette` and `props` (3 textures) of a stratum, or {} for an unknown id.
static func layers(id: StringName) -> Dictionary:
	var def := definition(id)
	if def == null:
		return {}
	return {
		"far": load(_LAYERS[id]["far"]) as Texture2D,
		"mid": load(_LAYERS[id]["mid"]) as Texture2D,
		"silhouette": def.silhouette,
		"props": def.props,
	}


## The room backdrop of a non-dive screen, or null when the screen has none.
static func room_for(screen: StringName) -> Texture2D:
	if not _ROOMS.has(screen):
		return null
	return load(_ROOMS[screen]) as Texture2D
