class_name BenchModel
extends RefCounted

## Everything the Salvage Press screen shows: a row per relic (badge, points, bank or
## melt, the pick), the focused relic's three-option tray, the live Archive Point
## preview against the quota, and what is left to do before CONFIRM.

## Rows that fit the screen; Bank All covers any beyond them.
const MAX_ROWS := 14


class Row:
	var index: int
	var dots: int
	var points: int
	var numeral: String
	var relic_name: String = ""
	var relic_id: String = ""
	var choice_label: String = ""
	var badge: TileBadges.Badge
	var choice: int
	var focused: bool
	var pick_title: String = ""
	var needs_pick: bool


class Option:
	var title: String
	var detail: String
	var card: RewardCard
	var selected: bool


var rows: Array[Row] = []
var hidden: int = 0
var focus: int = -1
var tray: Array[Option] = []
var tray_better: bool = false
var current: int = 0
var banked: int = 0
var projected: int = 0
var quota: int = 0
var reaches_quota: bool = false
var remaining: int = 0
var can_confirm: bool = false
var status: String = ""
var ledger: LedgerModel = null


static func from(session: GameSession) -> BenchModel:
	var model := BenchModel.new()
	var bench := session.bench()
	model.quota = session.run.state.level.quota
	model.current = session.run.state.archive_points
	model.ledger = LedgerModel.for_press(session)
	if bench == null:
		model.projected = model.current
		return model
	model.banked = bench.banked_points()
	model.projected = bench.projected_points()
	model.reaches_quota = model.projected >= model.quota
	model.can_confirm = bench.is_complete()
	model.focus = session.bench_focus if bench.choice_of(session.bench_focus) == SortingBench.Choice.MELT else -1
	for i in bench.relic_count():
		var choice := bench.choice_of(i)
		var unfinished := choice == SortingBench.Choice.UNDECIDED or (choice == SortingBench.Choice.MELT and bench.picked(i) == null)
		if unfinished:
			model.remaining += 1
		if i >= MAX_ROWS:
			model.hidden += 1
			continue
		model.rows.append(_row(bench, i, model.focus, choice, unfinished))
	if model.focus >= 0:
		model.tray_better = bench.is_better_tray(model.focus)
		model.tray = _options(bench, model.focus)
	model.status = _status(bench, model)
	return model


static func _row(bench: SortingBench, index: int, focus: int, choice: int, unfinished: bool) -> Row:
	var row := Row.new()
	var relic := bench.relics[index]
	row.index = index
	row.dots = relic.dots
	row.points = relic.points
	row.numeral = TileBadges.roman(relic.dots)
	row.relic_name = relic.relic_name
	row.relic_id = relic.relic_id
	row.choice_label = _choice_label(choice)
	row.badge = TileBadges.for_dots(relic.dots)
	row.choice = choice
	row.focused = index == focus
	row.needs_pick = choice == SortingBench.Choice.MELT and bench.picked(index) == null
	if bench.picked(index) != null:
		row.pick_title = DisplayNames.reward_title(bench.picked(index))
	return row


static func _options(bench: SortingBench, index: int) -> Array[Option]:
	var options: Array[Option] = []
	var chosen := bench.picked(index)
	for card in bench.tray(index):
		var option := Option.new()
		option.card = card
		option.title = DisplayNames.reward_title(card)
		option.detail = DisplayNames.reward_detail(card)
		option.selected = chosen != null and chosen.key() == card.key()
		options.append(option)
	return options


static func _choice_label(choice: int) -> String:
	if choice == SortingBench.Choice.BANK:
		return "Archived"
	if choice == SortingBench.Choice.MELT:
		return "Scrap"
	return ""


static func _status(bench: SortingBench, model: BenchModel) -> String:
	if bench.is_complete():
		return "READY: CONFIRM"
	var undecided := 0
	for i in bench.relic_count():
		if bench.choice_of(i) == SortingBench.Choice.UNDECIDED:
			undecided += 1
	if undecided > 0:
		return "%d RELIC%s LEFT TO CHOOSE" % [undecided, "" if undecided == 1 else "S"]
	return "PICK AN OPTION FOR THE MELTED RELIC" if model.remaining == 1 else "PICK AN OPTION FOR EACH MELTED RELIC"
