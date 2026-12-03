extends Control

signal archive_pressed(row: int)
signal scrap_pressed(row: int)
signal tray_pick(row: int, option: int)
signal archive_all_pressed
signal confirm_pressed
signal keep_one(choice: int)


func _ready() -> void:
	$ArchiveAllButton.pressed.connect(func() -> void: archive_all_pressed.emit())
	$ConfirmButton.pressed.connect(func() -> void: confirm_pressed.emit())
	$ConfirmButton.focus_mode = Control.FOCUS_ALL
	$ConfirmButton.grab_focus()


func show_state(model: BenchModel) -> void:
	if model == null:
		return
	$StatusLabel.text = model.status


func play_slam(_snap: LedgerSnap) -> void:
	pass
