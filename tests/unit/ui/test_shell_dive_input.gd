extends GutTest

## The dive screen inside the real Shell: the belt's mode button reaches the planner, and
## the dive's keys stop while a modal (Pause, Settings) is open over it.

const SHELL_SCENE := "res://src/ui/screens/Shell.tscn"

var _viewport: SubViewport
var _shell: Control


func before_each() -> void:
	_viewport = SubViewport.new()
	_viewport.disable_3d = true
	_viewport.size = Vector2i(1280, 720)
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child_autofree(_viewport)
	_shell = (load(SHELL_SCENE) as PackedScene).instantiate()
	_viewport.add_child(_shell)
	Run.start_seed(7)
	await wait_process_frames(3)


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_viewport.push_input(event)


func test_req_ui_001_mode_button_toggles_salvage_pick_up_and_drop() -> void:
	var dive: Control = _shell.get_node("ScreenHost/DiveScreen")
	var connections := dive.get_node("ConveyorStrip").get_signal_connection_list(&"mode_tapped")
	assert_gt(connections.size(), 0, "the dive listens to the belt's mode button")
	var session = Run.demo_session()
	var salvage: int = session.resolver().conveyor.slots.find(ConveyorState.ID_SALVAGE)
	Run.card_selected(salvage)
	assert_eq(TapRouter.mode_label(session), "PICK UP")
	Run.mode_pressed()
	assert_eq(TapRouter.mode_label(session), "DROP (tap loot)")


func test_req_ui_001_dive_keys_do_nothing_while_pause_is_open() -> void:
	_shell.open_modal(&"pause")
	await wait_process_frames(2)
	_press(&"legend")
	_press(&"slot_1")
	await wait_process_frames(2)
	var dive: Control = _shell.get_node("ScreenHost/DiveScreen")
	assert_false(dive.get_node("LegendPanel").visible, "L does not open the legend under Pause")
	assert_false(Run.demo_session().planner.has_selection(), "slot keys do not select under Pause")
	_shell.close_modal()
	await wait_process_frames(2)
	_press(&"legend")
	await wait_process_frames(2)
	assert_true(dive.get_node("LegendPanel").visible, "L works again after Resume")


func _visible_slots(dive: Control) -> int:
	var count := 0
	for slot in dive.get_node("SideMeters").find_child("Slots", true, false).get_children():
		count += 1 if slot.visible else 0
	return count


func test_req_ui_001_satchel_shows_the_lift_bag_slot() -> void:
	var dive: Control = _shell.get_node("ScreenHost/DiveScreen")
	var meters: SideMeters = dive.get_node("SideMeters")
	assert_eq(_visible_slots(dive), 3, "three slots by default")
	var resolver = Run.demo_session().resolver()
	resolver.backpack_bonus = 1
	meters.refresh()
	assert_eq(_visible_slots(dive), 4, "the Lift Bag adds a fourth slot")
	resolver.backpack_bonus = 0
	meters.refresh()
	assert_eq(_visible_slots(dive), 3)


func test_req_ui_001_legend_button_in_the_hud_opens_the_legend() -> void:
	var dive: Control = _shell.get_node("ScreenHost/DiveScreen")
	var button: Button = dive.get_node("SideMeters").find_child("LegendButton", true, false)
	assert_eq(button.tooltip_text, "Legend (L)")
	button.pressed.emit()
	await wait_process_frames(2)
	assert_true(dive.get_node("LegendPanel").visible)
