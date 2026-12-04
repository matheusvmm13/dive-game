extends GutTest

## Breathe restores X (its slot), the drain of the next turn follows, and the oxygen
## tube shows both: it rises to the restored level and then falls by the drain, with
## "O2 +X" and "O2 -drain" notes beside it.

const SHELL_SCENE := "res://src/ui/screens/Shell.tscn"
const SEED := 5
const START_O2 := 12

var _viewport: SubViewport
var _shell: Control
var _gauge: O2Gauge
var _meters: SideMeters


func before_each() -> void:
	_viewport = SubViewport.new()
	_viewport.disable_3d = true
	_viewport.size = Vector2i(1280, 720)
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child_autofree(_viewport)
	_shell = (load(SHELL_SCENE) as PackedScene).instantiate()
	_viewport.add_child(_shell)
	await wait_process_frames(2)
	Run.start_seed(SEED)
	await wait_process_frames(3)
	_meters = _shell.get_node("ScreenHost/DiveScreen/SideMeters")
	_gauge = _meters.get_node("Margin/Row/LeftColumn/MeterRow/O2Gauge")


func after_each() -> void:
	Run._session = null


func _breathe_slot() -> int:
	return Run._session.resolver().conveyor.slots.find(ConveyorState.ID_REBREATHER) + 1


func _notes() -> PackedStringArray:
	var found := PackedStringArray()
	for child in _meters.get_children():
		if child is Label:
			found.append((child as Label).text)
	return found


func test_breathe_restores_its_slot_strength_in_the_core() -> void:
	var s: GameSession = Run._session
	s.resolver().o2 = START_O2
	var slot := _breathe_slot()
	assert_gt(slot, 1, "Breathe starts past slot 1 in the default belt")
	Run.card_selected(slot - 1)
	var preview := s.planner.preview()
	assert_not_null(preview)
	assert_eq(preview.o2_restored, slot, "the preview restores X = the slot")
	assert_eq(preview.o2, START_O2 + slot - preview.o2_drain, "net air is X minus the drain")


func test_the_tube_rises_by_x_then_falls_by_the_drain_and_notes_name_both() -> void:
	var s: GameSession = Run._session
	s.resolver().o2 = START_O2
	var slot := _breathe_slot()
	Run.card_selected(slot - 1)
	Run.card_selected(slot - 1)
	assert_true(_gauge.is_playing_turn(), "the tube animates the turn")
	var peak := 0.0
	var last := 0.0
	var notes := PackedStringArray()
	for i in 40:
		await wait_process_frames(1)
		peak = maxf(peak, _gauge.shown_level())
		for text in _notes():
			if not notes.has(text):
				notes.append(text)
	await wait_seconds(1.6)
	last = _gauge.shown_level()
	var drain := 1
	assert_almost_eq(peak, float(START_O2 + slot), 0.6, "the tube reaches the restored level (+X)")
	assert_almost_eq(last, float(s.resolver().o2), 0.01, "and settles on the real air after the drain")
	assert_eq(s.resolver().o2, START_O2 + slot - drain)
	assert_true(notes.has("O2 +%d" % slot), "a +X note appears: %s" % [notes])
	assert_true(notes.has("O2 -%d" % drain), "a drain note appears: %s" % [notes])
