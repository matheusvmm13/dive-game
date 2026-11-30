class_name GadgetDeck
extends RefCounted

## Turns "draw N, keep K" announcements into random offers on the run's hand.
## Seeded so a run's gadget luck is reproducible.

var _rng := RandomNumberGenerator.new()


func _init(seed_value: int = 0) -> void:
	_rng.seed = seed_value


func attach(resolver: TurnResolver) -> void:
	var hand := resolver.run.hand
	resolver.gadgets_drawn.connect(func(draw_count: int, keep_count: int): hand.offer(_draw(draw_count), keep_count))


func _draw(count: int) -> Array[String]:
	var options: Array[String] = []
	for _i in count:
		options.append(Gadgets.ALL[_rng.randi_range(0, Gadgets.ALL.size() - 1)])
	return options
