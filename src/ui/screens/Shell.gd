extends Control

## The only main scene. It names the three autoloads and presenter types.
## Screens arrive as children of ScreenHost. This slice shows the four areas
## of the dive directly, so the first boot is the play column.

func _ready() -> void:
	if not Run.screen_requested.is_connected(_on_screen_requested):
		Run.screen_requested.connect(_on_screen_requested)
	apply_options(LaunchOptions.from_os())


func apply_options(options: LaunchOptions) -> void:
	if options.arg("--seed") != null or options.arg("--demo") != null:
		Run.start_seed(options.seed_value(1))


func go_to(_screen: StringName, _args: Dictionary = {}) -> void:
	pass


func open_modal(_screen: StringName) -> void:
	pass


func close_modal() -> void:
	pass


func _on_screen_requested(_screen: StringName, args: Dictionary) -> void:
	go_to(_screen, args)
