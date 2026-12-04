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


const _PROP_DIR := "res://assets/sprites/props/"
const _WALL_PROPS := {
	&"shallows": ["prop_wall_kelp_shallows_52x67.png", "prop_wall_coral_shallows_48x56.png", "prop_wall_bush_shallows_46x51.png"],
	&"streets": ["prop_wall_kelp_streets_52x67.png", "prop_wall_crate_streets_18x16.png", "prop_wall_bigcrate_streets_35x32.png"],
	&"tunnels": ["prop_wall_pipes_tunnels_53x33.png", "prop_wall_column_tunnels_16x32.png", "prop_wall_support_tunnels_24x48.png", "prop_wall_crate_tunnels_18x16.png"],
	&"foundations": ["prop_wall_pipes_foundations_53x33.png", "prop_wall_ventpipes_foundations_78x25.png", "prop_wall_column_foundations_16x32.png", "prop_wall_bigcrate_foundations_35x32.png"],
	&"vault": ["prop_wall_support_vault_24x48.png", "prop_wall_platform_vault_16x23.png", "prop_wall_terminal_vault_18x18.png", "prop_wall_column_vault_16x32.png"],
}
const _FISH := {
	"school": [32, "fish_school_%s_128x32.png"],
	"dart": [39, "fish_dart_%s_156x20.png"],
	"big": [54, "fish_big_%s_216x49.png"],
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


## The pack props that fill the shaft walls of a stratum (ART_BIBLE 4.3).
static func wall_props(id: StringName) -> Array[Texture2D]:
	var found: Array[Texture2D] = []
	for file: String in _WALL_PROPS.get(id, _WALL_PROPS[&"shallows"]):
		found.append(load(_PROP_DIR + file) as Texture2D)
	return found


## The seamless rock tile of a stratum's shaft walls.
static func wall_face(id: StringName) -> Texture2D:
	return load("res://assets/sprites/walls/wall_face_%s_64.png" % (id if _LAYERS.has(id) else &"shallows")) as Texture2D


## Fish sheets of a stratum: `{kind, texture, frame_width}` for school, dart and big.
static func fish(id: StringName) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var key := id if _LAYERS.has(id) else &"shallows"
	for kind: String in _FISH:
		found.append({
			"kind": kind,
			"texture": load("res://assets/sprites/fish/" + (_FISH[kind][1] % key)) as Texture2D,
			"frame_width": _FISH[kind][0],
		})
	return found
