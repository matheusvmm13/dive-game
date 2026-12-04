extends Control

signal action_pressed

var _session: GameSession = null


func _ready() -> void:
	$ActionButton.pressed.connect(func() -> void: action_pressed.emit())
	$ActionButton.focus_mode = Control.FOCUS_ALL
	$ActionButton.grab_focus()


func bind(session: GameSession) -> void:
	_session = session


func show_state(model: StratumResultModel) -> void:
	if model == null:
		return
	StratumResultModel.fill(model, _session)
	$HeadlineLabel.text = model.headline.to_upper()
	$HeadlineLabel.add_theme_color_override("font_color", _headline_colour(model.kind))
	if model.ledger != null:
		$LedgerGauge.set_model(model.ledger)
	$LedgerGauge.visible = model.ledger != null
	_fill_stats(model)
	var has_next := model.next_depth != ""
	$NextBacking.visible = has_next
	$NextStratum.visible = has_next
	$NextStratum/NameLabel.text = model.next_name
	$NextStratum/DepthLabel.text = model.next_depth
	$NextStratum/DivesLabel.text = model.next_dives
	$NextStratum/QuotaLabel.text = model.next_quota
	$WarningLabel.text = model.warning
	$ActionButton.text = model.action_text


func _fill_stats(model: StratumResultModel) -> void:
	for i in 4:
		var shown := i < model.stats.size()
		var name_label: Label = get_node("Stats/Stat%dName" % (i + 1))
		var value_label: Label = get_node("Stats/Stat%dValue" % (i + 1))
		name_label.visible = shown
		value_label.visible = shown
		if shown:
			name_label.text = model.stats[i][0]
			value_label.text = model.stats[i][1]


static func _headline_colour(kind: StratumResultModel.Kind) -> Color:
	if kind == StratumResultModel.Kind.LOST:
		return Palette.colour("amber")
	return Palette.colour("gold")
