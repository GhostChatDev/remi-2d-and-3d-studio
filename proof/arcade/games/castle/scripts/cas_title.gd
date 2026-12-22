class_name CasTitle
extends Node2D
## The front of the house at night: Orrin on the terrace, the moon behind the towers, and the ways one can choose.

const FLOOR_Y: float = 156.0
const POSTS: Array[float] = [28.0, 104.0]

var game: CasGame
var view := CasHeroView.new()
var back: Texture2D = load("res://games/castle/art/hall_back.png")
var tiles: Texture2D = load("res://games/castle/art/hall_tiles.png")
var clock: int = 0
var seed_text: String = ""
var step_i: int = 1
var warden := CasHero.new()
var _dark: CasDark
var _fog: CasDark
var _leaves: Array[Vector2] = []


func _ready() -> void:
	ActStep.reset()
	CasMusic.play("title")
	add_child(warden)
	warden.set_physics_process(false)      # only after it is in the tree, else the engine turns it on again
	warden.position = Vector2(66, FLOOR_Y)
	warden.st = "stand"
	warden.on_floor = true
	warden.view = view
	warden.painter = view.draw
	_dark = CasDark.make(false, Color(0.62, 0.62, 0.86))
	_fog = CasDark.make(true, Color.BLACK, Color("#8098d0"), 1.3)
	for n: Node in [_fog, _dark]:
		add_child(n)
	for i in 14:
		_leaves.append(Vector2(randf() * 320, randf() * 180))
	step_i = clampi(int(meta().best) + 1, 1, CasTurn.STEPS.size() - 1)
	new_seed()
	game.menu = main_menu()


func meta() -> Dictionary:
	return CasTurn.meta_from(game.saved.get("turn", {}))


func new_seed() -> void:
	seed_text = str(randi() % 1000000)


func main_menu() -> CasMenu:
	var rows: Array = []
	if game.saved.has("house"):
		var d: Dictionary = game.saved.house
		rows.append({"text": "The House: go on", "line": "Level %d, %s." % [int(d.level), CasHud.clock_text(int(d.steps))], "go": func() -> void: game.start_house(false)})
	rows.append({"text": "The House" if rows.is_empty() else "The House: from the start", "line": "One castle to explore. Find, open, come back.", "go": func() -> void:
		if game.saved.has("house"):
			_sure()
		else:
			game.start_house(true)})
	rows.append({"text": "The Turning House", "line": "A new house each night. One life, many tricks.", "go": func() -> void: game.menu = turn_menu()})
	rows.append({"text": "How to play", "line": "Keys and buttons.", "go": func() -> void: game.open_help(back_to_main)})
	rows.append({"text": "Sound and motion", "line": "Volumes, less shaking.", "go": func() -> void: game.open_settings(back_to_main)})
	rows.append({"text": "Back to the arcade", "line": "", "go": game.leave})
	var m := CasMenu.make("", rows, game.leave)
	m.bare = true
	m.at = Vector2(222, 120)
	return m


func back_to_main() -> void:
	game.menu = main_menu()


func _sure() -> void:
	game.menu = CasMenu.make("Start again?", [{"text": "No, keep my game", "go": back_to_main},
		{"text": "Yes, from the first door", "line": "The old game is lost when you next sit down in a chair.", "go": func() -> void: game.start_house(true)}], back_to_main)


func turn_menu() -> CasMenu:
	var kept := meta()
	var rows: Array = [
		{"text": "Go in", "line": "X and V strike, F and G are skills.", "go": func() -> void: game.start_turn(CasTurn.seed_of(seed_text if seed_text != "" else "0"), step_i)},
		{"text": "Step", "value": func() -> String: return "< %s >" % CasTurn.STEPS[step_i].title, "line": CasTurn.STEPS[step_i].line, "turn": func(d: int) -> void:
			step_i = clampi(step_i + d, 0, mini(maxi(int(kept.best), 0) + 1, CasTurn.STEPS.size() - 1))
			game.menu.rows[1].line = CasTurn.STEPS[step_i].line},
		{"text": "Seed", "value": func() -> String: return seed_text + ("_" if clock / 20 % 2 and game.menu.i == 2 else " "), "line": "Type a number or a word. Left and right change it, Enter rolls a new one.", "go": new_seed,
			"turn": func(d: int) -> void: seed_text = str(posmod(CasTurn.seed_of(seed_text) + d, 1000000))},
		{"text": "Back", "go": back_to_main}]
	var m := CasMenu.make("The Turning House", rows, back_to_main)
	m.wide = 224
	m.note = "Nights %d, won %d. Best: %s." % [kept.runs, kept.wins, "none yet" if int(kept.best) < 0 else "%s in %s" % [CasTurn.STEPS[int(kept.best)].title, CasHud.clock_text(int(kept.best_steps))]]
	return m


func step() -> void:
	pass


## Letters go into the seed while its row is chosen.
func _type(what: String) -> void:
	seed_text = seed_text.left(-1) if what == "\b" else (seed_text + what).left(10)


func _physics_process(_delta: float) -> void:
	clock += 1
	if game.menu != null and game.menu.title == "The Turning House":
		game.menu.typing = _type if game.menu.i == 2 else Callable()
	warden.steps += 1
	view.step(warden)
	for i in range(1, view.hair.size()):               # the wind comes from the right
		view.hair[i].x -= 0.12 * i * (0.7 + 0.5 * sin(clock * 0.03 + i))
	warden.show_picture()
	for i in _leaves.size():
		_leaves[i] += Vector2(-0.7 - 0.05 * i, 0.12 + 0.2 * sin(clock * 0.04 + i))
		if _leaves[i].x < -4:
			_leaves[i] = Vector2(324, randf() * 150)
	var beat := 1.0 + 0.05 * sin(clock * 0.2)
	var list: Array[Dictionary] = [{"at": Vector2(128, 58), "r": 150.0, "c": Color(0.5, 0.55, 0.75), "w": 0.8}, {"at": Vector2(222, 110), "r": 130.0, "c": Color(0.4, 0.3, 0.35), "w": 0.5}]
	for x in POSTS:
		list.append({"at": Vector2(x, FLOOR_Y - 28), "r": 76.0 * beat, "c": CasStage.WARM})
	_dark.show_lights(list, Vector2.ZERO, clock)
	_fog.show_lights(list, Vector2(roundf(clock * 0.2), 0), clock)
	_fog.position = Vector2.ZERO
	queue_redraw()


func _draw() -> void:
	draw_texture_rect_region(back, Rect2(0, 0, 320, 180), Rect2(0, 0, 320, 180))
	for i in _leaves.size():
		draw_rect(Rect2(_leaves[i].round(), Vector2(2, 1 + i % 2)), Color("#8a3048") if i % 3 else Color("#d8a848"))
	for x in 20:
		for y in 2:
			draw_texture_rect_region(tiles, Rect2(x * 16, FLOOR_Y + y * 16, 16, 16), SprTiles.region(SprTiles.ground(14 if y == 0 else 15)))
	for x in POSTS:                                      # stone posts with candles
		draw_rect(Rect2(x - 8, FLOOR_Y - 22, 16, 22), Color("#140c1c"))
		draw_rect(Rect2(x - 7, FLOOR_Y - 21, 14, 4), Color("#8f9fc0"))
		draw_rect(Rect2(x - 5, FLOOR_Y - 17, 10, 17), Color("#40446e"))
		draw_rect(Rect2(x - 5, FLOOR_Y - 17, 3, 17), Color("#5f6a94"))
		draw_rect(Rect2(x - 2, FLOOR_Y - 29, 4, 8), Color("#f4e8c8"))
		CasProps.flame(self, Vector2(x, FLOOR_Y - 29), clock / 6 + int(x))


func draw_over(on: CanvasItem) -> void:
	if game.menu == null or not game.menu.bare:
		return
	SprBig.text(on, "LOWCANDLE", Vector2(222, 14), 3, "gold")
	SprBig.text(on, "HOUSE", Vector2(222, 42), 3, "gold")
	on.draw_rect(Rect2(0, 166, 320, 14), Color(0.04, 0.02, 0.08, 0.72))
	SprFont.draw(on, game.menu.rows[game.menu.i].get("line", ""), Vector2(160 if game.saved.get("house_best", {}).is_empty() else 200, 169), Color("#d8c8e0"), {"align": 0.5})
	var best: Dictionary = game.saved.get("house_best", {})
	if not best.is_empty():
		SprFont.draw(on, "BEST %d %%  %s" % [int(best.percent), CasHud.clock_text(int(best.steps))], Vector2(4, 171), Color("#a8b8dc"), {"small": true, "outline": Color("#140c1c")})
