extends TestKit
## The launcher finds every game, and every game starts and runs for two seconds.


func run() -> void:
	var games := Launcher.games()
	for folder in DirAccess.get_directories_at("res://games"):
		check(games.any(func(g: Dictionary) -> bool: return g.folder == folder), "%s has a game.json that can be read" % folder)
	var front: Node = (load(Launcher.MAIN) as PackedScene).instantiate()
	root.add_child(front)
	await frames(2)
	var cards := front.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b is FrontCard)
	check(cards.size() == games.size() and games.all(func(g: Dictionary) -> bool: return cards.any(func(c: FrontCard) -> bool: return c.game.folder == g.folder)), "one button for each of %d games" % games.size())
	front.free()
	for game in games:
		var whole: bool = ["title", "line", "scene"].all(func(k: String) -> bool: return game.has(k)) and ResourceLoader.exists(game.get("scene", ""))
		check(whole, "%s: title, line and scene are there" % game.folder)
		if whole:
			var scene: Node = (load(game.scene) as PackedScene).instantiate()
			root.add_child(scene)
			await frames(120)
			check(is_instance_valid(scene), "%s runs for two seconds" % game.folder)
			scene.free()
			await frames(2)
