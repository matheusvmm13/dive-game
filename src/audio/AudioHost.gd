extends Node

## Autoload Audio (scene AudioHost.tscn: the players are child nodes). A thin host around
## AudioDirector: the director decides, this node plays. This script has no class_name: the
## autoload name is the global name.

const MUSIC_DB := -4.0
const AMBIENT_DB := -6.0

var _director := AudioDirector.new()
var _ambient_tween: Tween


func _ready() -> void:
	_director.bus_setter = _set_server_bus
	_director.load_defs()
	var heartbeat := $Heartbeat as AudioStreamPlayer
	heartbeat.stream = SfxBank.heartbeat()


func play_sfx(event: StringName) -> void:
	var plan := _director.sfx_plan(event)
	if plan.is_empty():
		return
	var player := get_node("Sfx%d" % plan["player"]) as AudioStreamPlayer
	player.stream = plan["stream"]
	player.volume_db = plan["volume_db"]
	player.play()
	if plan["haptic_ms"] > 0:
		Input.vibrate_handheld(plan["haptic_ms"])


func set_heartbeat(o2: int, on_dive: bool) -> void:
	var heartbeat := $Heartbeat as AudioStreamPlayer
	var wanted := _director.heartbeat_wanted(o2, on_dive)
	if wanted and not heartbeat.playing:
		heartbeat.play()
	elif not wanted and heartbeat.playing:
		heartbeat.stop()


func play_ambient(stratum_id: StringName) -> void:
	var plan := _director.ambient_plan(stratum_id)
	if plan.is_empty():
		return
	if _ambient_tween != null and _ambient_tween.is_valid():
		_ambient_tween.kill()
	var fade_in: StringName = plan["fade_in"]
	var fade_out: StringName = plan["fade_out"]
	# A killed crossfade never runs its stop callback: silence any loop the new plan does not name.
	for player_name in [&"AmbientA", &"AmbientB"]:
		if player_name != fade_in and player_name != fade_out:
			_silence(get_node(NodePath(player_name)) as AudioStreamPlayer)
	_ambient_tween = create_tween().set_parallel(true)
	var seconds: float = plan["seconds"] if MotionSetting.enabled else 0.01
	if fade_in != &"":
		var incoming := get_node(NodePath(fade_in)) as AudioStreamPlayer
		var stream: AudioStream = plan["stream"]
		if stream is AudioStreamWAV:
			stream = _looped(stream)
		incoming.stream = stream
		incoming.volume_db = AudioDirector.SILENT_DB
		incoming.play()
		_ambient_tween.tween_property(incoming, "volume_db", AMBIENT_DB, seconds)
	if fade_out != &"":
		var outgoing := get_node(NodePath(fade_out)) as AudioStreamPlayer
		_ambient_tween.tween_property(outgoing, "volume_db", AudioDirector.SILENT_DB, seconds)
		_ambient_tween.chain().tween_callback(outgoing.stop)


func play_music(track: StringName) -> void:
	var plan := _director.music_plan(track)
	if plan.is_empty():
		return
	var music := $Music as AudioStreamPlayer
	var stream: AudioStream = plan["stream"]
	if stream == null:
		music.stop()
		return
	if stream is AudioStreamWAV:
		stream = _looped(stream)
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	music.stream = stream
	music.volume_db = MUSIC_DB
	music.play()


func set_bus_volume(bus: StringName, db: float) -> void:
	_director.set_bus_volume(bus, db)


func credit_lines() -> Array[String]:
	return _director.credit_lines()


func _silence(player: AudioStreamPlayer) -> void:
	player.stop()
	player.volume_db = AudioDirector.SILENT_DB


func _looped(stream: AudioStreamWAV) -> AudioStreamWAV:
	var copy := stream.duplicate() as AudioStreamWAV
	var bytes_per_sample := 2 if copy.format == AudioStreamWAV.FORMAT_16_BITS else 1
	copy.loop_mode = AudioStreamWAV.LOOP_FORWARD
	copy.loop_begin = 0
	copy.loop_end = copy.data.size() / (bytes_per_sample * (2 if copy.stereo else 1))
	return copy


func _set_server_bus(bus_name: StringName, db: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index >= 0:
		AudioServer.set_bus_volume_db(index, db)
