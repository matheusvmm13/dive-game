extends GutTest

## Every screen scene opens, takes focus and can be walked with keys (REQ-UI-020), and the
## credits line follows the music files (REQ-AUDIO-003).

const SCREENS := {
	"Title": "res://src/ui/screens/TitleScreen.tscn",
	"Dive": "res://src/ui/screens/DiveScreen.tscn",
	"Bench": "res://src/ui/screens/BenchScreen.tscn",
	"StratumResult": "res://src/ui/screens/StratumResultScreen.tscn",
	"RunEnd": "res://src/ui/screens/RunEndScreen.tscn",
	"Codex": "res://src/ui/screens/CodexScreen.tscn",
	"Settings": "res://src/ui/screens/SettingsScreen.tscn",
	"Pause": "res://src/ui/screens/PauseScreen.tscn",
}

const DIVE_KEYS: Array[StringName] = [
	&"slot_1", &"slot_2", &"slot_3", &"slot_4", &"slot_5", &"preview_up", &"preview_down", &"confirm",
	&"cancel", &"flush", &"add_power_cell", &"tools", &"cycle_backpack", &"pause", &"legend",
]


func _buttons(node: Node, found: Array[BaseButton] = []) -> Array[BaseButton]:
	if node is BaseButton and (node as BaseButton).is_visible_in_tree() and not (node as BaseButton).disabled and (node as BaseButton).focus_mode != Control.FOCUS_NONE:
		found.append(node)
	for child in node.get_children():
		_buttons(child, found)
	return found


func _screen(path: String, model: Variant = null) -> Control:
	var screen := (load(path) as PackedScene).instantiate() as Control
	add_child_autofree(screen)
	if model != null and screen.has_method("show_state"):
		screen.show_state(model)
	return screen


func test_every_screen_scene_opens_without_a_model():
	for screen_name in SCREENS:
		var screen := _screen(SCREENS[screen_name])
		assert_not_null(screen, screen_name)
		if screen.has_method("show_state"):
			screen.show_state(null)
		await wait_process_frames(1)


func test_the_screens_with_buttons_give_one_of_them_the_focus():
	var models := {
		"Title": TitleModel.new(), "StratumResult": StratumResultModel.new(), "RunEnd": RunEndModel.new(),
		"Codex": CodexModel.new(), "Settings": SettingsModel.new(), "Pause": PauseModel.new(), "Bench": BenchModel.new(),
	}
	for screen_name in models:
		var screen := _screen(SCREENS[screen_name], models[screen_name])
		await wait_process_frames(2)
		var owner := screen.get_viewport().gui_get_focus_owner()
		assert_not_null(owner, "%s has no focus owner" % screen_name)
		if owner != null:
			assert_true(screen.is_ancestor_of(owner), "%s: the focus is outside the screen" % screen_name)


func test_req_ui_020_every_screen_works_with_keys_only():
	var models := {
		"Title": TitleModel.new(), "StratumResult": StratumResultModel.new(), "RunEnd": RunEndModel.new(),
		"Codex": CodexModel.new(), "Settings": SettingsModel.new(), "Pause": PauseModel.new(), "Bench": BenchModel.new(),
	}
	for screen_name in models:
		var screen := _screen(SCREENS[screen_name], models[screen_name])
		await wait_process_frames(2)
		var buttons := _buttons(screen)
		var start := screen.get_viewport().gui_get_focus_owner()
		assert_not_null(start, screen_name)
		if start == null:
			continue
		var reached := {}
		var current: Control = start
		for _i in 200:
			reached[current] = true
			var next := current.find_next_valid_focus()
			if next == null or next == start:
				break
			current = next
		for button in buttons:
			assert_true(reached.has(button), "%s: %s cannot be reached with the focus keys" % [screen_name, button.name])
	for action in DIVE_KEYS:
		assert_true(InputMap.has_action(String(action)), "the Dive key action %s exists" % action)
		assert_false(InputMap.action_get_events(String(action)).is_empty(), "%s has a key" % action)
	for action in [&"archive_all", &"cancel", &"ui_accept", &"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_focus_next"]:
		assert_true(InputMap.has_action(String(action)), "%s exists" % action)


func test_req_audio_003_runs_without_music_and_shows_credits():
	var director := AudioDirector.new()
	assert_null(director.music_stream(&"missing_track"), "a missing track is no error")
	assert_true(director.music_plan(&"missing_track")["stream"] == null)
	var settings := _screen(SCREENS["Settings"], SettingsModel.new())
	settings.show_credits([] as Array[String])
	var plain: String = settings.get_node("CreditsPanel/CreditsLabel").text
	assert_false(plain.contains("Pascal Belisle"))
	var lines: Array[String] = [AudioDirector.MUSIC_CREDIT]
	settings.show_credits(lines)
	var with_music: String = settings.get_node("CreditsPanel/CreditsLabel").text
	assert_true(with_music.contains("Pascal Belisle"))
	assert_true(with_music.begins_with(plain))
	assert_eq(director.credit_lines().size(), 1 if director.has_music() else 0)
