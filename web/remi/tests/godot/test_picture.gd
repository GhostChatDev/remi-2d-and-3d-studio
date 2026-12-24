extends TestKit
## The headless game cannot take a picture and must say so for every request.

func run() -> void:
	var game: RemiBridge = load("res://game/main.tscn").instantiate()
	get_root().add_child(game)
	await process_frame
	for request: Dictionary in [{"id": "p1", "wide": 1280}, {"id": "p2", "wide": []}, {"id": "p3", "wide": -10}, {"id": {}}, {}]:
		game.hear(JSON.stringify(request.merged({"do": "picture"})))
	await process_frame
	var replies := game.said.filter(func(word: Dictionary) -> bool: return word.e == "picture")
	var ids := replies.map(func(word: Dictionary) -> Variant: return word.get("id"))
	check(ids == ["p1", "p2", "p3", "", ""], "picture requests keep their IDs even with wrong or missing fields")
	check(replies.size() == 5 and replies.all(func(word: Dictionary) -> bool: return word.get("error") == "none" and not word.has("data")), "without a screen each reply honestly says there is no picture")
	game.hear('{"do":"play"}')
	await process_frame
	check(game.mode == GameMain.Mode.PLAY, "bad picture requests do not stop play")
	game.queue_free()
	await process_frame
