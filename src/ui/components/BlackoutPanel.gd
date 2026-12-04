class_name BlackoutPanel
extends Control

## The panel that opens when a dive ends in a blackout with dives left (GDD 7.2): BLACKOUT!, the
## relics and points that dropped into Lost Loot, the ledger gauge and one CONTINUE >> button.

signal continue_pressed

@onready var body: Label = $Body
@onready var ledger_gauge: LedgerGauge = $LedgerGauge
@onready var continue_button: Button = $ContinueButton


func _ready() -> void:
	continue_button.pressed.connect(func() -> void: continue_pressed.emit())


func show_summary(relics_lost: int, points_lost: int, ledger: LedgerModel) -> void:
	if relics_lost <= 0:
		body.text = "You surfaced nothing. Nothing was lost."
	else:
		body.text = "%d relic%s dropped into Lost Loot (%d points). Surface with them next dive." % [relics_lost, "" if relics_lost == 1 else "s", points_lost]
	if ledger != null:
		ledger_gauge.set_model(ledger)
	visible = true
	continue_button.grab_focus()
