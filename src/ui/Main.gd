extends Control

## Entry scene: builds the session and the screens and shows the right one.
## Command-line user args (after `--`): `--seed=N` picks the trench seed.

var session: GameSession

var game: GameScreen
var shop: ShopScreen
var result: ResultScreen
var offers: OfferOverlay


func _ready() -> void:
	session = GameSession.new(_seed_from_args())
	game = GameScreen.new()
	shop = ShopScreen.new()
	result = ResultScreen.new()
	offers = OfferOverlay.new()
	for screen in [game, shop, result, offers]:
		add_child(screen)
		screen.setup(session)
	var feedback := Feedback.new()
	add_child(feedback)
	feedback.setup(session)
	session.screen_changed.connect(_show_screen)
	_show_screen(session.screen)


func _show_screen(screen: int) -> void:
	game.visible = screen == GameSession.SCREEN_DIVING
	shop.visible = screen == GameSession.SCREEN_SHOP
	result.visible = screen == GameSession.SCREEN_RESULT


func _seed_from_args() -> int:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			return int(arg.get_slice("=", 1))
	return int(Time.get_unix_time_from_system())
