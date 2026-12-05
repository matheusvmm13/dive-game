extends GutTest

## The audio host's ambient loops (REQ-AUDIO-002): a crossfade that is cut short or a screen that
## leaves the dive must not leave a loop playing.

const HOST := preload("res://src/audio/AudioHost.tscn")
const SHELL := preload("res://src/ui/screens/Shell.tscn")


func after_each() -> void:
	MotionSetting.enabled = true
	MotionSetting.shake_enabled = true


func _playing(host: Node) -> Array[String]:
	var names: Array[String] = []
	for player_name in ["AmbientA", "AmbientB"]:
		if (host.get_node(player_name) as AudioStreamPlayer).playing:
			names.append(player_name)
	return names


func test_a_crossfade_cut_short_by_a_stop_leaves_no_loop_playing() -> void:
	MotionSetting.enabled = false
	var host: Node = autofree(HOST.instantiate())
	add_child(host)
	host.play_ambient(&"shallows")
	host.play_ambient(&"streets")
	host.play_ambient(&"")
	await wait_seconds(0.3)
	assert_eq(_playing(host), [] as Array[String], "both loops end")


func test_a_new_stratum_during_a_fade_keeps_one_loop_after_the_fade() -> void:
	MotionSetting.enabled = false
	var host: Node = autofree(HOST.instantiate())
	add_child(host)
	host.play_ambient(&"shallows")
	host.play_ambient(&"streets")
	host.play_ambient(&"tunnels")
	await wait_seconds(0.3)
	assert_eq(_playing(host).size(), 1, "only the last stratum plays")


func test_the_ambient_loop_stops_on_the_title_screen() -> void:
	MotionSetting.enabled = false
	var shell: Node = SHELL.instantiate()
	add_child_autofree(shell)
	await wait_process_frames(2)
	Run.start_seed(8)
	await wait_process_frames(3)
	assert_eq(_playing(Audio).size(), 1, "the dive plays its loop")
	shell.go_to(&"title")
	await wait_seconds(0.3)
	assert_eq(_playing(Audio), [] as Array[String], "the title is quiet")
