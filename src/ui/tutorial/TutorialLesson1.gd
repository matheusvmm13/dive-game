class_name TutorialLesson1
extends Control

## Root scene for Tutorial Lesson 1 (PC 16:9 HD 1280x720, Downwell-ish layout).
## Composes AbyssBackdrop, PlayColumn, SideMeters, ConveyorStrip, and CoachOverlay,
## injecting the existing Node-free core (GameSession / TutorialLevel / RunLoop /
## TurnMachine / TutorialCoach / TutorialProgress). On completion (Step 5 collapse
## dismissed, SKIP, or lesson won), marks progress completed and hands off to Main.

signal handoff_requested(scene_path: String)
signal lesson_completed

const MAIN_SCENE_PATH := "res://src/ui/Main.tscn"

@onready var backdrop: AbyssBackdrop = $AbyssBackdrop
@onready var play_column: PlayColumn = $LayoutMargin/MainVBox/PlaySlot/PlayColumn
@onready var side_meters: SideMeters = $SideMeters
@onready var conveyor_strip: ConveyorStrip = $LayoutMargin/MainVBox/ConveyorSlot/ConveyorStrip
@onready var modal_backdrop: ColorRect = $ModalBackdrop
@onready var modal_panel: PanelContainer = $ModalBackdrop/ModalCenter/ModalPanel
@onready var modal_title: Label = $ModalBackdrop/ModalCenter/ModalPanel/VBox/TitleLabel
@onready var modal_subtitle: Label = $ModalBackdrop/ModalCenter/ModalPanel/VBox/SubtitleLabel
@onready var modal_content: VBoxContainer = $ModalBackdrop/ModalCenter/ModalPanel/VBox/ContentBox
@onready var modal_action_btn: Button = $ModalBackdrop/ModalCenter/ModalPanel/VBox/ActionButton
@onready var coach_overlay: CoachOverlay = $CoachOverlay

## Injectable before entering the tree so headless tests stay isolated from user://.
var session: GameSession = null
var progress_path: String = TutorialProgress.DEFAULT_PATH
var launch_options: LaunchOptions = null
var auto_handoff: bool = true

var _progress: TutorialProgress = null
var _offer_model: OfferModel = null
var _handed_off: bool = false
var _last_step: int = TutorialCoach.Step.NONE


func _ready() -> void:
	var options := launch_options if launch_options != null else LaunchOptions.from_os()
	var preview := _preview_path(options)
	if not options.is_automated() and progress_path != "" and preview == "":
		_progress = TutorialProgress.new(progress_path)
	if session == null:
		if preview == "" and options.tutorial_lesson(_progress) != 1:
			_handoff_to_main()
			return
		session = GameSession.new(TutorialLevel.SEED, _progress)
		session.brief.enabled = false
		session.brief.dismiss()
		_start_session(preview)
	backdrop.apply_level(session.level_data)
	var feedback := Feedback.new()
	add_child(feedback)
	feedback.setup(session)
	_style_modal()
	_wire_children()
	_wire_session()
	play_column.bind(session)
	side_meters.bind(session)
	conveyor_strip.bind(session)
	resized.connect(func() -> void: _sync_coach.call_deferred())
	_sync_all()


## A painted level to try out: set by running a level scene (F6) or `--level=`.
func _preview_path(options: LaunchOptions) -> String:
	var path := LevelCatalog.take_preview()
	return path if path != "" else options.level_path()


## Lesson 1 itself, or a painted level scene played without the coach.
func _start_session(preview: String) -> void:
	var data := LevelReader.read_scene_path(preview) if preview != "" and preview != LevelCatalog.LESSON_1_PATH else null
	if data == null:
		session.start_tutorial(1)
		return
	if data.path_kinds.is_empty():
		push_error("Level %s has no path tiles; playing Lesson 1 instead." % preview)
		session.start_tutorial(1)
		return
	var problems := data.problems()
	if not problems.is_empty():
		push_warning("Level %s has problems: %s" % [preview, "; ".join(problems)])
	session.start_authored(data)


func _wire_children() -> void:
	play_column.row_tapped.connect(_on_row_tapped)
	conveyor_strip.card_tapped.connect(_on_card_tapped)
	conveyor_strip.flush_tapped.connect(_on_flush_tapped)
	conveyor_strip.confirm_tapped.connect(_on_confirm_tapped)
	conveyor_strip.cancel_tapped.connect(_on_cancel_tapped)
	conveyor_strip.mode_tapped.connect(_on_mode_tapped)
	side_meters.loot_tapped.connect(_on_loot_tapped)
	side_meters.power_cell_tapped.connect(_on_power_cell_tapped)
	side_meters.gadget_tapped.connect(_on_gadget_tapped)
	coach_overlay.dismiss_pressed.connect(_on_coach_dismiss)
	coach_overlay.skip_pressed.connect(_on_coach_skip)


func _wire_session() -> void:
	session.planner.changed.connect(_sync_all)
	session.turn_resolved.connect(_on_turn_resolved)
	session.screen_changed.connect(_on_screen_changed)
	session.tutorial.changed.connect(_on_tutorial_changed)


# --- child input mediation ---------------------------------------------------------

func _on_card_tapped(slot: int) -> void:
	if session.tutorial.permits_slot(slot):
		session.tap_card(slot)


func _on_flush_tapped(slot: int) -> void:
	if session.tutorial.permits_flush():
		session.tap_flush(slot)


func _on_confirm_tapped() -> void:
	if session.planner.is_confirmable():
		session.confirm()


func _on_cancel_tapped() -> void:
	if session.tutorial.permits_tray() and session.planner.has_selection():
		session.planner.clear()


func _on_mode_tapped() -> void:
	if session.tutorial.permits_tray():
		TapRouter.tray_tap(session, UiMetrics.BTN_MODE, 0)


func _on_row_tapped(row: int, column: int) -> void:
	if session.tutorial.permits_row(row):
		TapRouter.trench_tap(session, row, column)


func _on_loot_tapped(index: int) -> void:
	if session.tutorial.permits_tray():
		TapRouter.loot_tap(session, index)


func _on_power_cell_tapped(spend: int) -> void:
	if session.tutorial.permits_tray():
		TapRouter.tray_tap(session, UiMetrics.BTN_POWER_CELL, spend)


func _on_gadget_tapped(index: int) -> void:
	if session.tutorial.permits_tray():
		TapRouter.tray_tap(session, UiMetrics.BTN_GADGET, index)


func _on_coach_dismiss() -> void:
	var prompt := session.tutorial.prompt()
	var finishing_collapse := prompt != null and prompt.step == TutorialCoach.Step.COLLAPSE
	session.tutorial.dismiss()
	if finishing_collapse:
		_complete_lesson_and_handoff()


func _on_coach_skip() -> void:
	session.tutorial.skip()
	_complete_lesson_and_handoff()


# --- session callbacks -------------------------------------------------------------

func _on_turn_resolved(report: TurnReport, _cues: Array[int]) -> void:
	if report.legal:
		play_column.animate_diver_to_current()
	_sync_all()


func _on_screen_changed(screen: int) -> void:
	if screen == GameSession.SCREEN_DIVING:
		play_column.snap_diver_to_current()
		var plan := session.run.last_collapse
		if plan != null and session.run.state.dive_number > 1:
			play_column.begin_collapse(plan)
	_sync_all()


func _on_tutorial_changed() -> void:
	var plan := session.tutorial.take_collapse()
	if plan != null:
		play_column.begin_collapse(plan)
	var current := session.tutorial.prompt()
	var step_now := current.step if current != null else TutorialCoach.Step.NONE
	if _last_step == TutorialCoach.Step.COLLAPSE and step_now == TutorialCoach.Step.NONE and not _handed_off:
		_complete_lesson_and_handoff()
		return
	_last_step = step_now
	_sync_all()


func _sync_all() -> void:
	if session == null or _handed_off:
		return
	var hud := HudModel.from(session)
	backdrop.set_depth_and_alert(float(hud.depth), hud.vignette)
	play_column.refresh()
	side_meters.refresh()
	conveyor_strip.refresh()
	_sync_modal()
	_sync_coach()
	_sync_coach.call_deferred()


func _sync_coach() -> void:
	var prompt := session.tutorial.prompt()
	if prompt == null:
		coach_overlay.show_prompt(null, [] as Array[Rect2], [] as Array[Rect2])
		return
	var holes: Array[Rect2] = []
	var pulses: Array[Rect2] = []
	if prompt.slot > 0:
		holes.append(conveyor_strip.get_slot_global_rect(prompt.slot))
	if prompt.expected_row >= 0:
		holes.append(play_column.get_row_global_rect(prompt.expected_row))
	if prompt.o2:
		holes.append(side_meters.get_o2_global_rect())
	if prompt.tray:
		holes.append(side_meters.get_gadget_tray_global_rect())
	for slot in prompt.pulse_slots:
		pulses.append(conveyor_strip.get_slot_global_rect(slot))
	if prompt.submarine:
		pulses.append(play_column.get_row_global_rect(0))
	if prompt.trench:
		pulses.append(play_column.get_column_global_rect())
	coach_overlay.show_prompt(prompt, holes, pulses)


# --- between-dive modal (Salvage Press, Intermission, Gadget Offer, Result) --------

func _sync_modal() -> void:
	var has_offer := session.screen == GameSession.SCREEN_DIVING and session.run.state.hand.has_pending_offer()
	if has_offer:
		if _offer_model == null:
			_offer_model = OfferModel.new(session)
		_show_offer_modal()
		return
	_offer_model = null
	match session.screen:
		GameSession.SCREEN_WORKBENCH:
			_show_workbench_modal()
		GameSession.SCREEN_INTERMISSION:
			_show_intermission_modal()
		GameSession.SCREEN_RESULT:
			_show_result_modal()
		_:
			modal_backdrop.visible = false


func _clear_modal_content() -> void:
	for child in modal_content.get_children():
		child.queue_free()
	for conn in modal_action_btn.pressed.get_connections():
		modal_action_btn.pressed.disconnect(conn.callable)


func _show_workbench_modal() -> void:
	if not session.has_workbench():
		modal_backdrop.visible = false
		return
	modal_backdrop.visible = true
	_clear_modal_content()
	var model := WorkbenchModel.from(session)
	modal_title.text = "SALVAGE PRESS"
	modal_subtitle.text = "BANK = SCORE  |  MELT = TOOL   (%d / %d AP)" % [model.projected, model.quota]
	for row in model.rows:
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 8)
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "%s RELIC  (%d PTS)" % [row.numeral, row.points]
		lbl.add_theme_font_override("font", UiKit.number_font())
		lbl.add_theme_color_override("font_color", UiKit.INK)
		hbox.add_child(lbl)
		var bank_btn := _modal_btn("BANK", row.choice == Workbench.Choice.BANK)
		var melt_btn := _modal_btn("MELT", row.choice == Workbench.Choice.MELT and not row.needs_pick)
		var idx := row.index
		bank_btn.pressed.connect(func() -> void:
			session.bank_relic(idx)
			_sync_all())
		melt_btn.pressed.connect(func() -> void:
			session.melt_relic(idx)
			_sync_all())
		hbox.add_child(bank_btn)
		hbox.add_child(melt_btn)
		modal_content.add_child(hbox)
	if model.focus >= 0 and not model.tray.is_empty():
		var tray_title := Label.new()
		tray_title.text = "PICK ONE TOOL:"
		tray_title.add_theme_font_override("font", UiKit.font_for(UiKit.SMALL))
		tray_title.add_theme_color_override("font_color", UiKit.GOLD)
		modal_content.add_child(tray_title)
		for i in model.tray.size():
			var opt := model.tray[i]
			var opt_btn := _modal_btn("%s - %s" % [opt.title.to_upper(), opt.detail], opt.selected)
			opt_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var pick_i := i
			var focus_idx := model.focus
			opt_btn.pressed.connect(func() -> void:
				session.pick_melt(focus_idx, pick_i)
				_sync_all())
			modal_content.add_child(opt_btn)
	modal_action_btn.text = "CONFIRM" if model.can_confirm else model.status
	modal_action_btn.disabled = not model.can_confirm
	modal_action_btn.pressed.connect(func() -> void:
		session.confirm_workbench()
		_sync_all())


func _show_intermission_modal() -> void:
	modal_backdrop.visible = true
	_clear_modal_content()
	var surfaced := session.last_dive != null and session.last_dive.outcome == TurnResolver.OUTCOME_EXTRACTED
	modal_title.text = "SURFACED" if surfaced else "BLACKOUT!"
	modal_subtitle.text = "Empty-handed - ready for Dive %d." % (session.run.state.dive_number + 1) if surfaced \
		else "Dropped relics sit in a Ruin Stack on the bottom tile."
	modal_action_btn.text = "CONTINUE >>"
	modal_action_btn.disabled = false
	modal_action_btn.pressed.connect(func() -> void:
		session.continue_from_intermission()
		_sync_all())


func _show_offer_modal() -> void:
	modal_backdrop.visible = true
	_clear_modal_content()
	modal_title.text = "GADGETS FOUND"
	modal_subtitle.text = "Keep up to %d gadget(s)." % _offer_model.keep_limit
	for i in _offer_model.options.size():
		var id := _offer_model.options[i]
		var kept := _offer_model.kept.has(i)
		var btn := _modal_btn("%s - %s" % [DisplayNames.gadget(id).to_upper(), DisplayNames.gadget_hint(id)], kept)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var idx := i
		btn.pressed.connect(func() -> void:
			_offer_model.toggle_keep(idx)
			_sync_all())
		modal_content.add_child(btn)
	modal_action_btn.text = "DONE"
	modal_action_btn.disabled = not _offer_model.can_finish()
	modal_action_btn.pressed.connect(func() -> void:
		if _offer_model.finish():
			_offer_model = null
			_sync_all())


func _show_result_modal() -> void:
	modal_backdrop.visible = true
	_clear_modal_content()
	var model := ResultModel.from(session)
	modal_title.text = model.title
	modal_subtitle.text = model.subtitle
	modal_action_btn.disabled = false
	if session.won():
		modal_action_btn.text = "START FREE PLAY >>"
		modal_action_btn.pressed.connect(_complete_lesson_and_handoff)
	else:
		modal_action_btn.text = "RETRY LESSON 1"
		modal_action_btn.pressed.connect(func() -> void:
			session.retry_level()
			_sync_all())


func _modal_btn(label: String, active: bool) -> Button:
	var btn := Button.new()
	btn.text = label
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(72, 28)
	btn.add_theme_font_override("font", UiKit.font_for(UiKit.SMALL))
	btn.add_theme_font_size_override("font_size", 11)
	var box := StyleBoxFlat.new()
	box.bg_color = UiKit.ACTIVE_FILL if active else Color("#1D2E3F")
	box.border_color = UiKit.GOLD if active else UiKit.BRASS_DARK
	box.set_border_width_all(1)
	box.set_corner_radius_all(3)
	btn.add_theme_stylebox_override("normal", box)
	btn.add_theme_stylebox_override("hover", box)
	btn.add_theme_stylebox_override("pressed", box)
	btn.add_theme_color_override("font_color", UiKit.INK)
	return btn


func _style_modal() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.06, 0.10, 0.16, 0.96)
	box.border_color = UiKit.GOLD
	box.set_border_width_all(2)
	box.set_corner_radius_all(5)
	box.set_content_margin_all(16)
	modal_panel.add_theme_stylebox_override("panel", box)
	modal_title.add_theme_font_override("font", UiKit.font_for(UiKit.LARGE))
	modal_subtitle.add_theme_font_override("font", UiKit.number_font())
	modal_action_btn.add_theme_font_override("font", UiKit.font_for(UiKit.SMALL))


# --- completion & handoff ----------------------------------------------------------

func _complete_lesson_and_handoff() -> void:
	if _handed_off:
		return
	if _progress != null:
		_progress.mark_level_done(1)
		_progress.mark_completed()
	lesson_completed.emit()
	_handoff_to_main()


func _handoff_to_main() -> void:
	if _handed_off:
		return
	_handed_off = true
	handoff_requested.emit(MAIN_SCENE_PATH)
	if auto_handoff and get_tree() != null:
		get_tree().change_scene_to_file.call_deferred(MAIN_SCENE_PATH)
