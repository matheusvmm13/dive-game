class_name Feedback
extends Node

## Plays the sound and the haptic for each cue a resolved turn announces, and
## keeps the heartbeat running while oxygen is critical. All choices of *what*
## to play come from FeedbackCues / SfxBank; this node only owns the players.

const POOL_SIZE := 6

var _session: GameSession
var _players: Array[AudioStreamPlayer] = []
var _heart := AudioStreamPlayer.new()
var _next := 0
var _streams: Dictionary = {}


func setup(game: GameSession) -> void:
	_session = game
	_session.turn_resolved.connect(_on_turn_resolved)
	_session.screen_changed.connect(func(_screen): _update_heartbeat())


func _ready() -> void:
	for _i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)
	_heart.stream = SfxBank.heartbeat()
	_heart.volume_db = -6.0
	add_child(_heart)


func _on_turn_resolved(_report: TurnReport, cues: Array[int]) -> void:
	for cue in cues:
		_play(cue)
		var ms := FeedbackCues.haptic_ms(cue)
		if ms > 0:
			Input.vibrate_handheld(ms)
	_update_heartbeat()


func _play(cue: int) -> void:
	if not _streams.has(cue):
		_streams[cue] = SfxBank.for_cue(cue)
	var player := _players[_next]
	_next = (_next + 1) % POOL_SIZE
	player.stream = _streams[cue]
	player.play()


func _update_heartbeat() -> void:
	var beating := _session.screen == GameSession.SCREEN_DIVING and OxygenAlert.heartbeat(_session.resolver().o2)
	if beating and not _heart.playing:
		_heart.play()
	elif not beating and _heart.playing:
		_heart.stop()
