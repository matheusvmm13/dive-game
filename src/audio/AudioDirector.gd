class_name AudioDirector
extends RefCounted

## Everything the audio host decides, as plain data: which SFX def and which player of the pool,
## the ambient crossfade, the music file and its credit, the bus volumes. The host (a node) plays
## what the plans say; tests drive this object with a fake bus (`bus_setter`).

const SFX_DIR := "res://assets/data/sfx"
const SFX_PLAYERS := 6
const CROSSFADE_SECONDS := 2.0
const SILENT_DB := -80.0
const AMBIENT_DIR := "res://assets/audio/ambient"

## Settings names to bus names.
const BUS_NAMES := {&"master": &"Master", &"music": &"Music", &"sfx": &"Sfx"}

## Events that another event's sound covers (the JuiceTable names `scan` and `land`).
const ALIASES := {&"scan": &"tier_reveal"}

## Music tracks by name. The files are local to the owner's machine (licence, AGENTS section 9)
## and never committed; a missing file is not an error (REQ-AUDIO-003). The first file that exists wins.
const MUSIC_TRACKS := {
	&"level": [
		"res://assets/audio/music/SuperGrottoEScape Audio Music Files/SuperGrottoEscape.wav",
		"res://assets/audio/music/SuperGrottoEScape Audio Music Files/SuperGrottoEscape.ogg",
	],
}
const MUSIC_CREDIT := "Music: Super Grotto Escape by Pascal Belisle (ansimuz Super Grotto Escape pack)."

## Called as (bus name, db). The host points it at AudioServer; a test points it at a dictionary.
var bus_setter := Callable()
var defs: Dictionary = {}

var _next_player := 0
var _streams: Dictionary = {}
var _ambient_stratum: StringName = &""
var _ambient_on_a := false
var _ambient_playing := false
var _music_track: StringName = &""


func load_defs() -> void:
	defs.clear()
	for event in SfxBank.event_ids():
		var def := load("%s/%s.tres" % [SFX_DIR, event]) as SfxDef
		if def != null:
			defs[def.event] = def


func resolve(event: StringName) -> StringName:
	return ALIASES.get(event, event)


## The plan for one sound: the pool player (1 to 6), the stream, the volume and the haptic.
## Empty when the event has no sound.
func sfx_plan(event: StringName) -> Dictionary:
	var id := resolve(event)
	var def := defs.get(id) as SfxDef
	if def == null:
		return {}
	if not _streams.has(id):
		_streams[id] = def.stream if def.stream != null else SfxBank.for_event(id)
	_next_player = _next_player % SFX_PLAYERS + 1
	return {"player": _next_player, "stream": _streams[id], "volume_db": def.volume_db, "haptic_ms": def.haptic_ms}


## The heartbeat runs on a dive while oxygen is critical (`OxygenAlert.heartbeat`).
func heartbeat_wanted(o2: int, on_dive: bool) -> bool:
	return on_dive and OxygenAlert.heartbeat(o2)


## The crossfade for a stratum change: `fade_in` and `fade_out` are the player names
## (`AmbientA` and `AmbientB` swap each time). Empty when the stratum already plays.
## An empty id fades the loop out.
func ambient_plan(stratum_id: StringName) -> Dictionary:
	if stratum_id == _ambient_stratum and (_ambient_playing or stratum_id == &""):
		return {}
	var fade_out := &""
	if _ambient_playing:
		fade_out = &"AmbientA" if _ambient_on_a else &"AmbientB"
	_ambient_stratum = stratum_id
	if stratum_id == &"":
		_ambient_playing = false
		return {"fade_in": &"", "fade_out": fade_out, "seconds": CROSSFADE_SECONDS}
	_ambient_on_a = not _ambient_on_a
	_ambient_playing = true
	return {
		"fade_in": &"AmbientA" if _ambient_on_a else &"AmbientB",
		"fade_out": fade_out,
		"stream": ambient_stream(stratum_id),
		"seconds": CROSSFADE_SECONDS,
	}


func ambient_stream(stratum_id: StringName) -> AudioStream:
	var def := load("res://assets/data/strata/%s.tres" % stratum_id) as StratumDef
	return def.ambient_loop if def != null else null


## The file of a music track, or null when the owner's files are not on this machine.
func music_stream(track: StringName) -> AudioStream:
	for path in MUSIC_TRACKS.get(track, []):
		if ResourceLoader.exists(path):
			var stream := load(path) as AudioStream
			if stream != null:
				return stream
	return null


func music_plan(track: StringName) -> Dictionary:
	if track == _music_track:
		return {}
	_music_track = track
	if track == &"":
		return {"stream": null}
	return {"stream": music_stream(track)}


func has_music() -> bool:
	return music_stream(&"level") != null


## The music lines of Settings > Credits: the credit shows only when the files are present.
func credit_lines() -> Array[String]:
	var lines: Array[String] = []
	if has_music():
		lines.append(MUSIC_CREDIT)
	return lines


static func volume_db(linear: float) -> float:
	return SILENT_DB if linear <= 0.0001 else linear_to_db(clampf(linear, 0.0, 1.0))


func set_bus_volume(bus: StringName, db: float) -> void:
	var bus_name: StringName = BUS_NAMES.get(bus, bus)
	if bus_setter.is_valid():
		bus_setter.call(bus_name, db)
