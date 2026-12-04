extends GutTest

## Whether a carried relic's exact points are known: Sonar showed them, it came out of
## a face-up Ruin Stack, or it lay face-up after being dropped. Otherwise only its Dot
## Level (and so its point range) is known.

const Factory := preload("res://tests/support/trench_factory.gd")


func test_a_fresh_relic_is_unknown():
	assert_false(Treasure.of_dots(3, 8).known)


func test_a_face_down_pickup_stays_unknown():
	var dive := Factory.dive("..3", 3)
	SalvageCard.play_pickup(dive, 3)
	assert_false(dive.carried[0].known)


func test_a_sonar_revealed_pickup_is_known():
	var dive := Factory.dive("..3", 0)
	SonarCard.play(dive, 3)
	assert_true(dive.trench.tile_at(3).treasures[0].known)
	dive.depth = 3
	SalvageCard.play_pickup(dive, 3)
	assert_true(dive.carried[0].known)
	assert_true(dive.carried[0].known_identity)


func test_a_ruin_stack_pickup_is_known():
	var dive := Factory.dive("..", 2)
	var loot: Array[Treasure] = [Treasure.of_dots(2, 5), Treasure.of_dots(4, 13)]
	dive.trench.deposit_lost_loot(loot)
	SalvageCard.play_pickup(dive, 4)
	assert_eq(dive.carried.size(), 2)
	for treasure in dive.carried:
		assert_true(treasure.known)


func test_a_dropped_relic_lies_face_up_and_is_known_when_lifted_again():
	var dive := Factory.dive("3.", 1)
	SalvageCard.play_pickup(dive, 3)
	dive.depth = 2
	SalvageCard.play_drop(dive, 1, 0)
	dive.depth = 2
	SalvageCard.play_pickup(dive, 3)
	assert_true(dive.carried[0].known)


func test_known_survives_a_clone():
	var treasure := Treasure.of_dots(2, 5)
	treasure.known = true
	assert_true(treasure.clone().known)


func test_req_relic_005_reveal_flags_per_source():
	var dive := Factory.dive("..4.", 3)
	var tile := dive.trench.tile_at(3)
	assert_false(tile.revealed)
	assert_false(tile.treasures[0].known)
	assert_false(tile.treasures[0].known_identity)
	## Failed Salvage: tier only.
	SalvageCard.play_pickup(dive, 1)
	assert_true(tile.revealed)
	assert_false(tile.treasures[0].known)
	assert_false(tile.treasures[0].known_identity)
	## Sonar: tier, identity and points.
	var sonar_dive := Factory.dive("..3.", 0)
	SonarCard.play(sonar_dive, 1)
	var sonar_tile := sonar_dive.trench.tile_at(3)
	assert_true(sonar_tile.revealed)
	assert_true(sonar_tile.treasures[0].known)
	assert_true(sonar_tile.treasures[0].known_identity)
	## Pick-up: tier and identity; points only if already known.
	var pick := Factory.dive("..2.", 3)
	SalvageCard.play_pickup(pick, 2)
	assert_true(pick.carried[0].known_identity)
	assert_false(pick.carried[0].known)
