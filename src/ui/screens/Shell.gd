extends Control

## The only main scene. Screen scenes are instanced into ScreenHost.
## Pause and Settings open in ModalHost. This is the only scene that names
## Run, Profile and Audio.

const _SCREENS := {
	&"title": preload("res://src/ui/screens/TitleScreen.tscn"),
	&"dive": preload("res://src/ui/screens/DiveScreen.tscn"),
	&"bench": preload("res://src/ui/screens/BenchScreen.tscn"),
	&"stratum_result": preload("res://src/ui/screens/StratumResultScreen.tscn"),
	&"run_end": preload("res://src/ui/screens/RunEndScreen.tscn"),
	&"codex": preload("res://src/ui/screens/CodexScreen.tscn"),
	&"settings": preload("res://src/ui/screens/SettingsScreen.tscn"),
	&"pause": preload("res://src/ui/screens/PauseScreen.tscn"),
}

var _screen: StringName = &"title"
var _back_to_pause: bool = false
var _booted: bool = false


func _ready() -> void:
	theme = load("res://src/ui/theme/main_theme.tres")
	if not Run.screen_requested.is_connected(_on_screen_requested):
		Run.screen_requested.connect(_on_screen_requested)
	if not Run.state_changed.is_connected(_on_state_changed):
		Run.state_changed.connect(_on_state_changed)
	if get_parent() == get_tree().root:
		_boot_disk()
	apply_options(LaunchOptions.from_os())


func _boot_disk() -> void:
	_booted = true
	ContentLoader.ensure()
	var store := SaveStore.new("user://")
	Profile.load_from(store)
	var settings := Profile.view_models().settings
	MotionSetting.enabled = settings.motion
	MotionSetting.shake_enabled = settings.screen_shake
	Run.use_save_dir("user://")


func apply_options(options: LaunchOptions) -> void:
	# One progress object: the lesson check and the coach share it, so Skip
	# writes the same file the next launch reads. A demo run must not touch it.
	var progress: TutorialProgress = null
	if not options.is_automated():
		progress = TutorialProgress.new()
	Run.set_tutorial(progress)
	var lesson := options.tutorial_lesson(progress)
	if options.arg("--seed") != null or options.arg("--demo") != null:
		Run.start_seed(options.seed_value(1))
		if options.arg("--demo") != null:
			var driver := DemoDriver.new()
			add_child(driver)
			driver.setup(Run.demo_session(), str(options.arg("--shots", "")), true)
	elif lesson > 0:
		Run.start_lesson(lesson)
	else:
		Run.show_title()


func go_to(screen: StringName, _args: Dictionary = {}) -> void:
	if not _SCREENS.has(screen):
		return
	if _booted and (screen == &"codex" or screen == &"title" or screen == &"run_end"):
		Profile.load_from(SaveStore.new("user://"))
	_screen = screen
	_apply_backdrop(screen)
	var host := $ScreenHost
	for child in host.get_children():
		host.remove_child(child)
		child.free()
	var view := (_SCREENS[screen] as PackedScene).instantiate()
	host.add_child(view)
	if $ModalHost.visible:
		view.process_mode = Node.PROCESS_MODE_DISABLED
	_wire(view)
	Run.attach_screen(view)
	if view.has_method("show_state"):
		view.show_state(_model_for(screen))


func _apply_backdrop(screen: StringName) -> void:
	var room := StratumView.room_for(screen)
	$RoomBackdrop.texture = room
	$RoomBackdrop.visible = room != null
	$Backdrop.visible = room == null
	if screen == &"dive":
		var model: Variant = Run.view_models().dive
		if model != null:
			$Backdrop.apply_stratum(StratumView.id_from_name(model.hud.stratum_name))


func open_modal(screen: StringName) -> void:
	$ModalHost.visible = true
	_set_screen_processing(false)
	for child in $ModalHost.get_children():
		$ModalHost.remove_child(child)
		child.free()
	if not _SCREENS.has(screen):
		return
	var view := (_SCREENS[screen] as PackedScene).instantiate()
	$ModalHost.add_child(view)
	_wire(view)
	if view.has_method("show_state"):
		view.show_state(_model_for(screen))


func close_modal() -> void:
	_back_to_pause = false
	$ModalHost.visible = false
	_set_screen_processing(true)
	for child in $ModalHost.get_children():
		$ModalHost.remove_child(child)
		child.free()


## The screen under a modal takes no input and runs nothing until the modal closes.
func _set_screen_processing(on: bool) -> void:
	for child in $ScreenHost.get_children():
		child.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


func _on_screen_requested(screen: StringName, args: Dictionary) -> void:
	# The click that asked for this screen is still on the stack. Freeing that
	# screen now is refused ("Object is locked"). Show it on the next idle.
	call_deferred("_show_requested", screen, args)


func _show_requested(screen: StringName, args: Dictionary) -> void:
	if not is_inside_tree():
		return
	if screen == &"pause":
		_back_to_pause = false
		open_modal(screen)
	elif screen == &"settings":
		open_modal(screen)
	else:
		close_modal()
		go_to(screen, args)


func _on_state_changed() -> void:
	_refresh($ScreenHost)
	_refresh($ModalHost)


func _refresh(host: Node) -> void:
	if host.get_child_count() != 1:
		return
	var view := host.get_child(0)
	if view.has_method("show_state"):
		view.show_state(_model_for(_screen_of(view)))


func _model_for(screen: StringName) -> Variant:
	if screen == &"codex":
		return Profile.view_models().codex
	if screen == &"settings":
		return Profile.view_models().settings
	var views := Run.view_models()
	if screen == &"dive":
		return views.dive
	if screen == &"title":
		return views.title
	if screen == &"bench":
		return views.bench
	if screen == &"stratum_result":
		return views.stratum_result
	if screen == &"run_end":
		return views.run_end
	if screen == &"pause":
		return views.pause
	return null


func _wire(view: Node) -> void:
	_connect(view, &"new_run_pressed", Callable(Run, &"new_run_pressed"))
	_connect(view, &"continue_pressed", Callable(Run, &"continue_pressed"))
	_connect(view, &"codex_pressed", Callable(Run, &"codex_pressed"))
	_connect(view, &"training_pressed", Callable(Run, &"training_pressed"))
	_connect(view, &"quit_pressed", Callable(Run, &"quit_pressed"))
	_connect(view, &"settings_pressed", _on_settings_pressed)
	_connect(view, &"resume_pressed", _on_resume)
	_connect(view, &"quit_confirmed", Callable(Run, &"quit_confirmed"))
	_connect(view, &"back_pressed", _on_back)
	_connect(view, &"card_selected", Callable(Run, &"card_selected"))
	_connect(view, &"tile_chosen", Callable(Run, &"tile_chosen"))
	_connect(view, &"preview_moved", Callable(Run, &"preview_moved"))
	if view.has_signal(&"archive_all_pressed"):
		_connect(view, &"confirm_pressed", Callable(Run, &"bench_confirm_pressed"))
	else:
		_connect(view, &"confirm_pressed", Callable(Run, &"confirm_pressed"))
	_connect(view, &"cancel_pressed", Callable(Run, &"cancel_pressed"))
	_connect(view, &"flush_pressed", Callable(Run, &"flush_pressed"))
	_connect(view, &"flush_at", Callable(Run, &"flush_at"))
	_connect(view, &"power_cell_added", Callable(Run, &"power_cell_added"))
	_connect(view, &"mode_pressed", Callable(Run, &"mode_pressed"))
	_connect(view, &"tool_chosen", Callable(Run, &"tool_chosen"))
	_connect(view, &"backpack_cycled", Callable(Run, &"backpack_cycled"))
	_connect(view, &"pause_requested", Callable(Run, &"pause_requested"))
	_connect(view, &"coach_skipped", Callable(Run, &"coach_skipped"))
	_connect(view, &"coach_dismissed", Callable(Run, &"coach_dismissed"))
	_connect(view, &"archive_all_pressed", Callable(Run, &"archive_all_pressed"))
	_connect(view, &"archive_pressed", Callable(Run, &"archive_pressed"))
	_connect(view, &"scrap_pressed", Callable(Run, &"scrap_pressed"))
	_connect(view, &"tray_pick", Callable(Run, &"tray_pick"))
	_connect(view, &"action_pressed", Callable(Run, &"result_action"))
	_connect(view, &"done_pressed", Callable(Run, &"run_end_done"))
	_connect(view, &"remap_captured", _on_remap)
	_connect(view, &"reset_keys_pressed", _on_reset_keys)
	_connect(view, &"volume_changed", _on_volume)
	_connect(view, &"toggle_changed", _on_toggle)


func _connect(view: Node, signal_name: StringName, target: Callable) -> void:
	if view.has_signal(signal_name) and not view.is_connected(signal_name, target):
		view.connect(signal_name, target)


func _on_settings_pressed() -> void:
	_back_to_pause = _screen == &"dive" or _modal_is(&"pause")
	call_deferred("open_modal", &"settings")


func _on_resume() -> void:
	call_deferred("close_modal")


func _on_back() -> void:
	if _modal_is(&"settings") or _modal_is(&"pause"):
		_on_settings_back()
		return
	Run.back_pressed()


func _on_settings_back() -> void:
	call_deferred("_finish_settings_back")


func _finish_settings_back() -> void:
	if not is_inside_tree():
		return
	if _back_to_pause:
		_back_to_pause = false
		open_modal(&"pause")
	else:
		close_modal()


func _on_remap(action: StringName, event: InputEvent) -> void:
	var message := Profile.remap_action(action, event)
	var view := _modal_view()
	if view != null and view.has_method("show_remap_error"):
		view.show_remap_error(message)
	if view != null and view.has_method("refresh_keys"):
		view.refresh_keys()


func _on_reset_keys() -> void:
	Profile.reset_keys()
	var view := _modal_view()
	if view != null and view.has_method("refresh_keys"):
		view.refresh_keys()


func _on_volume(bus: StringName, linear: float) -> void:
	Audio.set_bus_volume(bus, linear_to_db(maxf(linear, 0.0001)))
	Profile.set_bus(bus, linear)


func _on_toggle(toggle_name: StringName, on: bool) -> void:
	Profile.set_toggle(toggle_name, on)
	if toggle_name == &"motion":
		MotionSetting.enabled = on
	elif toggle_name == &"screen_shake":
		MotionSetting.shake_enabled = on


func _screen_of(view: Node) -> StringName:
	match view.name:
		"TitleScreen":
			return &"title"
		"DiveScreen":
			return &"dive"
		"BenchScreen":
			return &"bench"
		"StratumResultScreen":
			return &"stratum_result"
		"RunEndScreen":
			return &"run_end"
		"CodexScreen":
			return &"codex"
		"SettingsScreen":
			return &"settings"
		"PauseScreen":
			return &"pause"
	return _screen


func _modal_is(screen: StringName) -> bool:
	var view := _modal_view()
	return view != null and view.name == "%sScreen" % String(screen).capitalize().replace(" ", "")


func _modal_view() -> Node:
	if not $ModalHost.visible or $ModalHost.get_child_count() != 1:
		return null
	return $ModalHost.get_child(0)
