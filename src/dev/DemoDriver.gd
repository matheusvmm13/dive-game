class_name DemoDriver
extends Node

## Dev tool: lets the DemoBot play the game on screen at a watchable pace,
## pausing between "select" (preview visible) and "commit". With a directory it
## also saves 2x screenshots of the real viewport at the interesting moments.
## Start with: godot res://src/ui/StageShell.tscn -- --demo [--seed=7] [--shots=/dir]

const PREVIEW_SECONDS := 0.9
const SETTLE_SECONDS := 1.1
const INTERMISSION_SECONDS := 1.6

var finished: bool = false

var _session: GameSession
var _bot: DemoBot
var _shots_dir: String = ""
var _shot_count: int = 0
var _previews_shot: int = 0
var _timer: Timer = null
var _committing: bool = false


func setup(game: GameSession, shots_dir: String, auto_run: bool = false) -> void:
	_session = game
	_bot = DemoBot.new(game)
	_shots_dir = shots_dir
	if shots_dir != "":
		DirAccess.make_dir_recursive_absolute(shots_dir)
	if auto_run:
		_timer = Timer.new()
		_timer.one_shot = true
		_timer.timeout.connect(tick)
		add_child(_timer)
		_timer.start(1.0)


## One half-step: either select and show a preview, or commit what was selected.
func tick() -> void:
	if _committing:
		var committed := _bot.commit()
		_committing = false
		_capture_if_wanted("after-%s" % committed.replace(" ", "-").replace(":", ""), false)
		_schedule(SETTLE_SECONDS)
		return
	var screen_before := _session.screen
	var label := _bot.plan()
	if label == DemoBot.DONE:
		_capture("result")
		finished = true
		_schedule(3.0)
		return
	if label == DemoBot.STUCK:
		finished = true
		return
	if screen_before == GameSession.SCREEN_INTERMISSION:
		_capture("intermission")
		_committing = true
		_schedule(INTERMISSION_SECONDS)
		return
	_capture_if_wanted("preview-%s" % label.replace(" ", "-").replace(":", ""), true)
	_committing = true
	_schedule(PREVIEW_SECONDS)


func _schedule(seconds: float) -> void:
	if _timer != null:
		_timer.start(seconds)
		if finished and seconds >= 3.0:
			_timer.timeout.disconnect(tick)
			_timer.timeout.connect(func(): get_tree().quit())


func _capture_if_wanted(label: String, is_preview: bool) -> void:
	if _shots_dir == "":
		return
	if is_preview:
		_previews_shot += 1
		if _previews_shot > 6:
			return
	elif _shot_count % 3 != 0:
		_shot_count += 1
		return
	_capture(label)


## Waits for the frame that shows the current state to be drawn, then saves it.
func _capture(label: String) -> void:
	if _shots_dir == "":
		return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		return
	image.resize(540, 960, Image.INTERPOLATE_NEAREST)
	_shot_count += 1
	image.save_png("%s/%02d-%s.png" % [_shots_dir, _shot_count, label])
