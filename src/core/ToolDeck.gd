class_name ToolDeck
extends RefCounted

## Random tool luck, seeded so a run is reproducible: turns "draw N, keep K"
## announcements into offers on the run's hand, and draws Salvage Press trays.

var _rng := RandomNumberGenerator.new()


func _init(seed_value: int = 0) -> void:
	_rng.seed = seed_value


func attach(resolver: TurnResolver) -> void:
	var hand := resolver.run.hand
	resolver.tools_drawn.connect(func(draw_count: int, keep_count: int) -> void:
		hand.offer(_draw(draw_count, _pool(resolver)), keep_count))


func rng() -> RandomNumberGenerator:
	return _rng


func draw_one(pool: Array) -> String:
	return pool[_rng.randi_range(0, pool.size() - 1)]


## Up to `count` distinct cards from `candidates`, in random order.
func pick(candidates: Array[RewardCard], count: int) -> Array[RewardCard]:
	var pool := candidates.duplicate()
	var chosen: Array[RewardCard] = []
	while chosen.size() < count and not pool.is_empty():
		chosen.append(pool.pop_at(_rng.randi_range(0, pool.size() - 1)))
	return chosen


func _pool(resolver: TurnResolver) -> Array[String]:
	if resolver.run.unlocked_tools.is_empty():
		return Tools.as_strings()
	return resolver.run.unlocked_tools


func _draw(count: int, pool: Array[String] = []) -> Array[String]:
	if pool.is_empty():
		pool = Tools.as_strings()
	var options: Array[String] = []
	for _i in count:
		options.append(draw_one(pool))
	return options
