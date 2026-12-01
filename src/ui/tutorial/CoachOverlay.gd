class_name CoachOverlay
extends Control

## Tutorial spotlight and prompt card overlay for TutorialLesson1.
## Anchors PromptPanel bottom-right so it clears PlayColumn, SideMeters, and
## ConveyorStrip at 1152x648, 1280x720, and 1920x1080.

signal dismiss_pressed
signal skip_pressed

const DIM_COLOUR := Color(0.0, 0.0, 0.04, 0.36)

const STEP_TAGS := {
	TutorialCoach.Step.BELT: "STEP 1 / 5  -  SLOT POWER",
	TutorialCoach.Step.SLIDE: "STEP 2 / 5  -  BELT SLIDE",
	TutorialCoach.Step.PICKUP: "STEP 3 / 5  -  SALVAGE & O2",
	TutorialCoach.Step.LOW_AIR: "STEP 4 / 5  -  LOW OXYGEN",
	TutorialCoach.Step.COLLAPSE: "STEP 5 / 5  -  TRENCH COLLAPSE",
	TutorialCoach.Step.WORKBENCH: "SALVAGE PRESS",
	TutorialCoach.Step.GADGET: "GADGETS",
}

@onready var _prompt_panel: PanelContainer = $PromptPanel
@onready var _step_label: Label = $PromptPanel/VBox/StepLabel
@onready var _body_label: Label = $PromptPanel/VBox/BodyLabel
@onready var _hint_label: Label = $PromptPanel/VBox/HintLabel
@onready var _continue_btn: Button = $PromptPanel/VBox/Buttons/ContinueButton
@onready var _skip_btn: Button = $PromptPanel/VBox/Buttons/SkipButton

var _prompt: TutorialCoach.Prompt = null
var _holes: Array[Rect2] = []
var _pulses: Array[Rect2] = []
var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_panel()
	_continue_btn.pressed.connect(func() -> void: dismiss_pressed.emit())
	_skip_btn.pressed.connect(func() -> void: skip_pressed.emit())
	_prompt_panel.visible = false


func get_prompt_global_rect() -> Rect2:
	return _prompt_panel.get_global_rect() if _prompt_panel != null and _prompt_panel.visible else Rect2()


func show_prompt(prompt: TutorialCoach.Prompt, holes: Array[Rect2], pulses: Array[Rect2]) -> void:
	_prompt = prompt
	_holes = holes
	_pulses = pulses
	if not is_node_ready():
		return
	if _prompt == null:
		_prompt_panel.visible = false
		queue_redraw()
		return
	_prompt_panel.visible = true
	_step_label.text = STEP_TAGS.get(_prompt.step, "TUTORIAL")
	_body_label.text = _prompt.text
	var locked := _prompt.expected_slot > 0
	_continue_btn.visible = not locked
	_hint_label.visible = locked
	if _prompt.step == TutorialCoach.Step.COLLAPSE:
		_continue_btn.text = "FINISH >>"
	else:
		_continue_btn.text = "CONTINUE"
	if _prompt.step == TutorialCoach.Step.BELT:
		_hint_label.text = "Tap Propellers (3), then Row 3 twice."
	elif _prompt.step == TutorialCoach.Step.PICKUP:
		_hint_label.text = "Tap Salvage (3) twice to grab the relic."
	else:
		_hint_label.text = ""
	queue_redraw()


func _process(delta: float) -> void:
	if not visible or _prompt == null:
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	if _prompt == null:
		return
	var canvas := Rect2(Vector2.ZERO, size)
	if _prompt.dim and not _holes.is_empty():
		var local_holes: Array[Rect2] = []
		for rect in _holes:
			if rect.size.x > 0.0 and rect.size.y > 0.0:
				local_holes.append(_to_local_rect(rect).grow(5.0))
		if not local_holes.is_empty():
			for dim_rect in SpotlightMask.dim_rects(canvas, local_holes):
				draw_rect(dim_rect, DIM_COLOUR)
	var pulse := 0.55 + 0.45 * sin(_time * 6.0)
	for rect in _holes:
		if rect.size.x > 0.0 and rect.size.y > 0.0:
			draw_rect(_to_local_rect(rect).grow(4.0), Color(UiKit.GOLD, pulse), false, 3.0)
	for rect in _pulses:
		if rect.size.x > 0.0 and rect.size.y > 0.0:
			draw_rect(_to_local_rect(rect).grow(4.0), Color(UiKit.GOOD, pulse), false, 3.0)


func _to_local_rect(global_rect: Rect2) -> Rect2:
	return Rect2(global_rect.position - global_position, global_rect.size)


func _style_panel() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = UiKit.PARCHMENT
	box.border_color = UiKit.GOLD
	box.set_border_width_all(2)
	box.set_corner_radius_all(4)
	box.set_content_margin_all(10)
	_prompt_panel.add_theme_stylebox_override("panel", box)
	_step_label.add_theme_font_override("font", UiKit.font_for(UiKit.SMALL))
	_body_label.add_theme_font_override("font", UiKit.number_font())
	_hint_label.add_theme_font_override("font", UiKit.font_for(UiKit.SMALL))
	_style_button(_continue_btn, UiKit.ACTIVE_FILL, UiKit.GOOD, UiKit.INK)
	_style_button(_skip_btn, UiKit.BRASS_DARK, UiKit.BRASS_LIGHT, UiKit.INK)


func _style_button(btn: Button, bg: Color, border: Color, ink: Color) -> void:
	for state_name in ["normal", "hover", "pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = bg.lightened(0.10) if state_name == "hover" else bg
		box.border_color = border
		box.set_border_width_all(1)
		box.set_corner_radius_all(3)
		btn.add_theme_stylebox_override(state_name, box)
	btn.add_theme_font_override("font", UiKit.font_for(UiKit.SMALL))
	btn.add_theme_color_override("font_color", ink)
