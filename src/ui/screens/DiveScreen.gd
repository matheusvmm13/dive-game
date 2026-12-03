extends Control

signal card_selected(slot: int)
signal tile_chosen(depth: int, lane: int)
signal preview_moved(step: int)
signal confirm_pressed
signal cancel_pressed
signal flush_pressed
signal power_cell_added
signal tool_chosen(index: int)
signal backpack_cycled
signal pause_requested
signal blackout_continue_pressed
signal coach_dismissed
signal coach_skipped


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	grab_focus()


func show_state(_model: DiveModel) -> void:
	pass


func play_turn(_view: TurnView) -> void:
	pass


func show_coach(prompt: String) -> void:
	$CoachOverlay.visible = prompt != ""


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"slot_1"):
		_emit_card(0)
	elif event.is_action_pressed(&"slot_2"):
		_emit_card(1)
	elif event.is_action_pressed(&"slot_3"):
		_emit_card(2)
	elif event.is_action_pressed(&"slot_4"):
		_emit_card(3)
	elif event.is_action_pressed(&"slot_5"):
		_emit_card(4)
	elif event.is_action_pressed(&"preview_up"):
		preview_moved.emit(-1)
	elif event.is_action_pressed(&"preview_down"):
		preview_moved.emit(1)
	elif event.is_action_pressed(&"confirm"):
		confirm_pressed.emit()
	elif event.is_action_pressed(&"cancel"):
		cancel_pressed.emit()
	elif event.is_action_pressed(&"flush"):
		flush_pressed.emit()
	elif event.is_action_pressed(&"add_power_cell"):
		power_cell_added.emit()
	elif event.is_action_pressed(&"tools"):
		tool_chosen.emit(0)
	elif event.is_action_pressed(&"cycle_backpack"):
		backpack_cycled.emit()
	elif event.is_action_pressed(&"pause"):
		pause_requested.emit()
	else:
		return
	get_viewport().set_input_as_handled()


func _emit_card(slot: int) -> void:
	card_selected.emit(slot)
