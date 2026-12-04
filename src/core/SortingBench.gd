class_name SortingBench
extends RefCounted

## The Salvage Press (locked rules §4): after a safe surface every relic in the
## backpack is either Banked (its points go to the level quota) or Melted (it
## becomes one pick from a three-option tray, see ScrapTray). Confirm is allowed once
## every relic is assigned; only banked relics add Archive Points.

enum Choice { UNDECIDED, BANK, MELT }

var relics: Array[Treasure] = []
var confirmed: bool = false

var _run: RunState
var _deck: ToolDeck
var _choices: Array[Choice] = []
var _trays: Array = []
var _picks: Array = []


func _init(carried: Array[Treasure], run: RunState, deck: ToolDeck) -> void:
	_run = run
	_deck = deck
	for relic in carried:
		relics.append(relic.clone())
		if not relic.relic_id.is_empty() and not run.training:
			run.codex.note_bench(relic.relic_id)
		_choices.append(Choice.UNDECIDED)
		_trays.append([] as Array[RewardCard])
		_picks.append(null)


func relic_count() -> int:
	return relics.size()


func choice_of(index: int) -> Choice:
	return _choices[index] if _valid(index) else Choice.UNDECIDED


func bank(index: int) -> bool:
	if confirmed or not _valid(index):
		return false
	_choices[index] = Choice.BANK
	_picks[index] = null
	return true


## Opens the relic's tray (made once, when it is first melted).
func melt(index: int) -> bool:
	if confirmed or not _valid(index):
		return false
	_choices[index] = Choice.MELT
	_picks[index] = null
	if _trays[index].is_empty():
		## M1: every tool is unlocked until M2 Codex unlocks.
		var unlocked := _run.unlocked_tools if not _run.unlocked_tools.is_empty() else Tools.as_strings()
		_trays[index] = ScrapTray.offer(relics[index], _run, _deck, unlocked, _taken())
	if _trays[index].is_empty():
		_choices[index] = Choice.UNDECIDED
		return false
	return true


func tray(index: int) -> Array[RewardCard]:
	if not _valid(index) or _choices[index] != Choice.MELT:
		return [] as Array[RewardCard]
	return _trays[index]


func is_better_tray(index: int) -> bool:
	return _valid(index) and ScrapTray.is_better(relics[index].dots)


## Chooses option `option` of a melted relic's tray. A lasting option another relic
## already took is refused.
func pick(index: int, option: int) -> bool:
	if confirmed or not _valid(index) or _choices[index] != Choice.MELT:
		return false
	var options: Array[RewardCard] = _trays[index]
	if option < 0 or option >= options.size():
		return false
	var card := options[option]
	if ScrapTray.is_unique(card):
		for other in _picks.size():
			if other != index and _picks[other] != null and _picks[other].key() == card.key():
				return false
	_picks[index] = card
	return true


func picked(index: int) -> RewardCard:
	return _picks[index] if _valid(index) else null


func bank_count() -> int:
	return _choices.count(Choice.BANK)


func melt_count() -> int:
	return _choices.count(Choice.MELT)


func banked_points() -> int:
	var total := 0
	for i in relics.size():
		if _choices[i] == Choice.BANK:
			total += relics[i].points
	return total


## Archive Points the run would hold if the bench were confirmed now.
func projected_points() -> int:
	return _run.archive_points + banked_points()


func is_complete() -> bool:
	for i in relics.size():
		if _choices[i] == Choice.UNDECIDED or (_choices[i] == Choice.MELT and _picks[i] == null):
			return false
	return true


## Banks the points and applies the melt picks. Works once, and only when complete.
func confirm() -> bool:
	if confirmed or not is_complete():
		return false
	_run.archive_points += banked_points()
	for i in relics.size():
		if _choices[i] == Choice.MELT:
			ScrapTray.apply(_picks[i], _run)
	confirmed = true
	return true


func _valid(index: int) -> bool:
	return index >= 0 and index < relics.size()


func _taken() -> Array[RewardCard]:
	var taken: Array[RewardCard] = []
	for card in _picks:
		if card != null:
			taken.append(card)
	return taken
