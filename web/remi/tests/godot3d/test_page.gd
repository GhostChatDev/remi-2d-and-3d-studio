extends TestKit
## The 3D game with its ear for the page: every person, land, sky and dial is worn while it runs, nonsense does no harm, and a weak phone gets less to paint.

var page: Node


func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	page = root.get_node("RemiPage")
	var n := 0
	while (page._main == null or not GameMain.showing()) and n < 200:
		await process_frame
		n += 1
	check(GameMain.showing(), "the hero stands on the stage")
	for who: String in page.WHO:
		_say({"do": "wear", "game": {"hero": {"who": who, "hair": "#123456"}, "isle": "village", "sky": "night"}})
		await frames(3)
		var hero := GameMain.hero
		check(GameData.BODY == page.WHO[who] and GameData.SKY == "night" and GameData.LAND == GameData.ISLES.village.land, "%s in the village at night" % who)
		var bodies := hero.model.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.mesh != null and not m.is_queued_for_deletion())
		check(bodies.size() <= 3, "%s is painted in %d pieces" % [who, bodies.size()])
		check(_colour(hero.model, "hair").is_equal_approx(Color("#123456")), "%s wears the colour" % who)
		for clip: String in page.MOVES:
			check(hero.moves.has_animation(clip), "%s can %s" % [who, clip])
	_say({"do": "wear", "game": {"hero": {"who": "ysa", "hair": "#654321"}, "isle": "village", "sky": "night"}})
	await frames(2)
	check(_colour(GameMain.hero.model, "hair").is_equal_approx(Color("#654321")), "another colour while the same one stands there")
	for isle: String in GameData.ISLES:
		for sky: String in GameData.SKIES:
			_say({"do": "wear", "game": {"isle": isle, "sky": sky}})
			await frames(2)
			check(GameMain.showing() and GameMain.hero.is_inside_tree(), "%s, %s" % [isle, sky])
	check(page.arcade == null, "nobody chose the arcade look, so it is not there")
	_say({"do": "wear", "game": {"look": "arcade"}})
	var first: CanvasLayer = page.arcade
	_say({"do": "wear", "game": {"look": "arcade", "sky": "night"}})
	check(first != null and page.arcade == first and first.layer < 1, "chosen it lies there once, under the words and buttons, also in another land")
	for odd: Variant in ["smooth", 7, null, []]:
		_say({"do": "wear", "game": {"look": "arcade"}})
		_say({"do": "wear", "game": {"look": odd}})
		check(page.arcade == null, "%s takes it away" % str(odd))
	var air := func() -> int: return page._main.land.find_children("*", "GameAir", true, false).size()
	check(air.call() == 0, "nobody chose the dream look, so there is no such air")
	_say({"do": "wear", "game": {"look": "dream", "sky": "evening"}})
	await frames(3)
	check(air.call() == 1 and page.arcade == null, "chosen it hangs in the land, without the arcade look")
	_say({"do": "wear", "game": {"sky": "evening"}})
	await frames(3)
	check(air.call() == 0, "and goes again")
	for odd: String in ["", "x", "[]", "7", "{}", '{"do":7}', '{"do":"wear"}', '{"do":"wear","game":{"hero":7,"isle":[],"sky":{},"feel":"x"}}', '{"do":"wear","game":{"feel":{"speed":"x"},"hero":{"who":"nobody","hair":"red;"}}}', '{"do":"move","clip":"fly"}', '{"do":"turn","by":"x"}']:
		page.hear(odd)
	await frames(3)
	check(GameMain.showing() and GameData.ISLE == "isles" and GameData.BODY == page.WHO.mira, "nonsense brings the first game, not an error")
	_say({"do": "wear", "game": {"feel": {"speed": 100, "jump": 100, "foes": 100}}})
	var fast: float = GameData.HERO.speed
	var strong: int = GameData.FOE.hp
	_say({"do": "wear", "game": {"feel": {"speed": 0, "jump": 0, "foes": 0}}})
	check(fast > GameData.HERO.speed and strong > GameData.FOE.hp, "the dials turn both ways")
	_say({"do": "wear", "game": {}})
	check(GameData.HERO.speed == page._first.hero.speed and GameData.HERO.jump == page._first.hero.jump and GameData.FOE.hp == page._first.foe.hp, "in the middle everything is as tested")
	_say({"do": "play"})
	await frames(5)
	check(page._main.mode == "play", "it plays")
	page.level = 0
	page._slow = 0.0
	page._pictures = 0
	page.set_process(false)
	for i in 130:
		page.watch(1.0 / 60.0)
	check(page.level == 0, "a fast phone keeps the whole picture")
	page.watch(3.0)
	check(page.level == 0, "one long picture is no verdict")
	for i in 200:
		page.watch(1.0 / 20.0)
	check(GameAir.strong == 0, "and the lightest air")
	check(page.level == page.LEVELS.size() - 1 and root.scaling_3d_scale < 0.7, "a weak one gets less, and no less than the last step")
	_say({"do": "studio"})
	await frames(3)
	check(GameMain.showing() and _shadows() == 0, "back in the studio, and the new light has no shadow either")


func _say(what: Dictionary) -> void:
	page.hear(JSON.stringify(what))


func _shadows() -> int:
	return page._main.find_children("*", "DirectionalLight3D", true, false).filter(func(l: DirectionalLight3D) -> bool: return l.shadow_enabled).size()


## What the joined body says of one of its pieces.
func _colour(model: Node, piece: String) -> Color:
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if m.has_meta("pieces"):
			var i: int = (m.get_meta("pieces") as Array).find_custom(func(p: Array) -> bool: return p[0] == piece)
			if i >= 0:
				return (m.material_override as ShaderMaterial).get_shader_parameter("flats")[i]
	return Color.TRANSPARENT
