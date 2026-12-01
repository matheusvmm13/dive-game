class_name ShotDriver
extends Node

## Shared helpers for the dev tour drivers: let frames pass and save a 2x
## screenshot of the real viewport.

var _session: GameSession
var _dir: String
var _count: int = 0
## Prefix file names with the running shot number (off when the names are fixed).
var _numbered: bool = true


func _prepare(game: GameSession, shots_dir: String) -> void:
	_session = game
	_dir = shots_dir
	DirAccess.make_dir_recursive_absolute(_dir)


func _destination(depth: int, column: int = -1) -> TurnPlanner.Destination:
	return _session.planner.destinations().filter(func(d: TurnPlanner.Destination) -> bool:
		return d.depth == depth and (column < 0 or d.column == column))[0]


func _settle(frames: int) -> void:
	for _i in frames:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		return
	image.resize(540, 960, Image.INTERPOLATE_NEAREST)
	_count += 1
	image.save_png("%s/%02d-%s.png" % [_dir, _count, label] if _numbered else "%s/%s.png" % [_dir, label])
