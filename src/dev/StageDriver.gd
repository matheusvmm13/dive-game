class_name StageDriver
extends Node

## Dev tool: resizes the window and saves stills of the whole stage shell (the abyssal
## backdrop and the centred play column with its side chrome), unlike the other drivers which save only
## the 270x480 game viewport. Fixed file names, no numbering.
## Start with: godot res://src/ui/StageShell.tscn -- --stage-shots=DIR

const MOBILE := Vector2i(540, 960)
const TALL_PHONE := Vector2i(432, 936)
const DESKTOP := Vector2i(1600, 900)

var _shell: StageShell
var _dir: String


func setup(shell: StageShell, shots_dir: String) -> void:
	_shell = shell
	_dir = shots_dir
	DirAccess.make_dir_recursive_absolute(_dir)
	_play.call_deferred()


func _play() -> void:
	var session: GameSession = _shell.main.session
	session.restart(7)
	await _window(MOBILE)
	await _still("mobile-column")
	await _window(TALL_PHONE)
	await _still("mobile-tall-phone")
	await _window(DESKTOP)
	await _still("desktop-column")
	_set_carried(session, [Vector3i(2, 5, 1), Vector3i(3, 8, 1), Vector3i(4, 13, 0)])
	session.run.state.research_points = 11
	await _settle(6)
	await _still("desktop-carrying-ledger")
	await _relics(session)
	await _belt(session)
	await _deep(session)
	await _o2_pulse(session)
	get_tree().quit()


func _relics(session: GameSession) -> void:
	session.restart(7)
	await _window(MOBILE)
	await _settle(8)
	await _still("relic-tiles")
	var sheet := BadgeSheet.new()
	_shell.main.add_child(sheet)
	await _settle(4)
	await _still("tile-key-every-kind")
	sheet.queue_free()


func _belt(session: GameSession) -> void:
	session.restart(7)
	await _window(MOBILE)
	session.planner.tap_card(5)
	await _settle(4)
	session.planner.focus_destination(_destination(session, 3))
	await _settle(4)
	await _still("conveyor-preview")
	session.confirm()
	await _wait(0.07)
	await _still("conveyor-slide")


func _deep(session: GameSession) -> void:
	await _wait(1.0)
	session.start_free_level(7, 2)
	await _window(MOBILE)
	session.resolver().depth = 14
	var game: GameScreen = _shell.main.game
	game._reset_view()
	await _settle(8)
	await _still("deep-trench")
	_set_carried(session, [Vector3i(3, 8, 1)])
	game._cue_visuals(FeedbackCues.GRAB)
	game._cue_visuals(FeedbackCues.MOVE)
	await _wait(0.12)
	await _still("fx-bubbles-and-puff")
	game._cue_visuals(FeedbackCues.DENIED)
	await _wait(0.1)
	await _still("diver-hurt-pose")


func _o2_pulse(session: GameSession) -> void:
	session.restart(7)
	await _window(MOBILE)
	session.resolver().o2 = 6
	await _settle(4)
	var game: GameScreen = _shell.main.game
	while sin(game._time * EdgePulse.RATE) < 0.95:
		await _settle(1)
	await _still("o2-edge-pulse")


func _set_carried(session: GameSession, relics: Array) -> void:
	var loot: Array[Treasure] = []
	for entry in relics:
		var treasure := Treasure.of_dots(entry.x, entry.y)
		treasure.known = entry.z == 1
		loot.append(treasure)
	session.resolver().set_carried(loot)


func _destination(session: GameSession, depth: int) -> TurnPlanner.Destination:
	return session.planner.destinations().filter(func(d: TurnPlanner.Destination) -> bool: return d.depth == depth)[0]


func _window(size: Vector2i) -> void:
	get_window().size = size
	await _settle(6)
	_shell.relayout(Vector2(size))
	await _settle(3)
	_shell.main.game.pointer.touch = size != DESKTOP


func _settle(frames: int) -> void:
	for _i in frames:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _still(label: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		return
	image.save_png("%s/%s.png" % [_dir, label])
