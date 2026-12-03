extends Control

## The only main scene. Screen scenes are instanced into ScreenHost.
## Pause and Settings open in ModalHost.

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


func _ready() -> void:
	if not Run.screen_requested.is_connected(_on_screen_requested):
		Run.screen_requested.connect(_on_screen_requested)
	var options := LaunchOptions.from_os()
	apply_options(options)


func apply_options(options: LaunchOptions) -> void:
	var lesson := options.tutorial_lesson(TutorialProgress.new())
	if options.arg("--seed") != null or options.arg("--demo") != null:
		Run.start_seed(options.seed_value(1))
		go_to(&"dive")
	elif lesson > 0:
		Run.start_lesson(lesson)
		go_to(&"dive")
	else:
		go_to(&"title")


func go_to(screen: StringName, _args: Dictionary = {}) -> void:
	if not _SCREENS.has(screen):
		return
	var host := $ScreenHost
	for child in host.get_children():
		host.remove_child(child)
		child.free()
	var view := (_SCREENS[screen] as PackedScene).instantiate()
	host.add_child(view)
	if view.has_method("show_state"):
		view.show_state(_model_for(screen))


func open_modal(screen: StringName) -> void:
	$ModalHost.visible = true
	for child in $ModalHost.get_children():
		$ModalHost.remove_child(child)
		child.free()
	if not _SCREENS.has(screen):
		return
	$ModalHost.add_child((_SCREENS[screen] as PackedScene).instantiate())


func close_modal() -> void:
	$ModalHost.visible = false
	for child in $ModalHost.get_children():
		$ModalHost.remove_child(child)
		child.free()


func _on_screen_requested(screen: StringName, args: Dictionary) -> void:
	if screen == &"pause" or screen == &"settings":
		open_modal(screen)
	else:
		close_modal()
		go_to(screen, args)


func _model_for(screen: StringName) -> Variant:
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
