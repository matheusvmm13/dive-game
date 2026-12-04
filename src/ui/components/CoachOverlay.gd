class_name CoachOverlay
extends Control

## Tutorial spotlight and prompt card overlay for TutorialLesson1.
## Anchors PromptPanel bottom-right so it clears PlayColumn, SideMeters, and
## ConveyorStrip at 1152x648, 1280x720, and 1920x1080. The dim and the rings come
## from the Spotlight shader on the `Spotlight` node.

signal dismiss_pressed
signal skip_pressed

const MAX_RECTS := 6

const STEP_TAGS := {
	TutorialCoach.Step.BELT: "STEP 1 / 5  -  SLOT POWER",
	TutorialCoach.Step.SLIDE: "STEP 2 / 5  -  BELT SLIDE",
	TutorialCoach.Step.PICKUP: "STEP 3 / 5  -  SALVAGE & O2",
	TutorialCoach.Step.LOW_AIR: "STEP 4 / 5  -  LOW OXYGEN",
	TutorialCoach.Step.COLLAPSE: "STEP 5 / 5  -  TRENCH COLLAPSE",
	TutorialCoach.Step.WORKBENCH: "SALVAGE PRESS",
	TutorialCoach.Step.GADGET: "GADGETS",
}

@onready var _spotlight: ColorRect = $Spotlight
@onready var _prompt_panel: PanelContainer = $PromptPanel
@onready var _step_label: Label = $PromptPanel/VBox/StepLabel
@onready var _body_label: Label = $PromptPanel/VBox/BodyLabel
@onready var _hint_label: Label = $PromptPanel/VBox/HintLabel
@onready var _continue_btn: Button = $PromptPanel/VBox/Buttons/ContinueButton
@onready var _skip_btn: Button = $PromptPanel/VBox/Buttons/SkipButton

var _prompt: TutorialCoach.Prompt = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_continue_btn.pressed.connect(func() -> void: dismiss_pressed.emit())
	_skip_btn.pressed.connect(func() -> void: skip_pressed.emit())
	_prompt_panel.visible = false
	resized.connect(func() -> void: (_spotlight.material as ShaderMaterial).set_shader_parameter("area_size", size))
	_apply_spotlight([] as Array[Rect2], [] as Array[Rect2], false)


func get_prompt_global_rect() -> Rect2:
	return _prompt_panel.get_global_rect() if _prompt_panel != null and _prompt_panel.visible else Rect2()


func show_prompt(prompt: TutorialCoach.Prompt, holes: Array[Rect2], pulses: Array[Rect2]) -> void:
	_prompt = prompt
	if not is_node_ready():
		return
	if _prompt == null:
		_prompt_panel.visible = false
		_apply_spotlight([] as Array[Rect2], [] as Array[Rect2], false)
		return
	_apply_spotlight(holes, pulses, _prompt.dim)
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


func _apply_spotlight(holes: Array[Rect2], pulses: Array[Rect2], dim: bool) -> void:
	var material := _spotlight.material as ShaderMaterial
	var hole_rects := _packed(holes)
	var pulse_rects := _packed(pulses)
	material.set_shader_parameter("holes", hole_rects[0])
	material.set_shader_parameter("pulses", pulse_rects[0])
	material.set_shader_parameter("hole_count", hole_rects[1])
	material.set_shader_parameter("pulse_count", pulse_rects[1])
	material.set_shader_parameter("dim_on", dim)
	material.set_shader_parameter("area_size", size)


## Local rects as a fixed-size vec4 array and how many of them are real.
func _packed(rects: Array[Rect2]) -> Array:
	var packed := PackedVector4Array()
	var count := 0
	for rect in rects:
		if count >= MAX_RECTS:
			break
		if rect.size.x > 0.0 and rect.size.y > 0.0:
			var local := Rect2(rect.position - global_position, rect.size)
			packed.append(Vector4(local.position.x, local.position.y, local.size.x, local.size.y))
			count += 1
	while packed.size() < MAX_RECTS:
		packed.append(Vector4.ZERO)
	return [packed, count]
