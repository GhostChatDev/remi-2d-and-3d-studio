extends TestKit
## Own moves of the hero (godot/moves.gd): the key poses in choices.json are those of the kit, a changed pose becomes pictures that the hero wears,
## the rules stay as they are, and the way back leads exactly to the tested pictures. Run by tests/godot.js.

const Choices := preload("res://remi/choices.gd")
const FAR: Dictionary = {"run": 4.0, "dash": 2.5, "sword_final": 2.0}      # px a joint may lie elsewhere in a move of key poses: eight for the run, holds that stand stiller; the others: 0.5

var game: RemiBridge
var limits := Choices.new()


func run() -> void:
	_from_the_kit()
	_looks_like_the_tested()
	for f in DirAccess.get_files_at(RemiMoves.KEPT) if DirAccess.dir_exists_absolute(RemiMoves.KEPT) else PackedStringArray():
		DirAccess.remove_absolute(RemiMoves.KEPT.path_join(f))
	await _open()
	await _page_sees()
	await _wears()
	await _back()
	await _loops()
	await _other_hero()
	await _poses()
	await _nonsense()
	await _on_the_way()
	await _full()
	await _begins_with()
	await _dance()
	await _points()


func _from_the_kit() -> void:
	var tool: GDScript = load("res://remi_tests/moves_tool.gd")
	var other := PackedStringArray()
	for clip: String in DrwMoves.ALL.keys() + ["cheer"]:
		var here: Dictionary = limits.all.moves.get(clip, {})
		if here.is_empty():
			other.append(clip + " is missing")
			continue
		var kit: Dictionary = tool.about(clip)
		if _plain(kit.merged({"keys": limits.moves({clip: _plain(kit.keys)})[clip]}, true)) != _plain(here):
			other.append(clip)
	check(other.is_empty() and limits.all.moves.size() == DrwMoves.ALL.size() + 1, "all %d moves of choices.json are those of the kit, and one more is his dance %s (else: tools/moves.gd, tools/make_choices.py)" % [DrwMoves.ALL.size(), other])

	for clip: String in GameAims.ALL.keys().filter(func(c: String) -> bool: return not GameAims.ALL[c].has("tracks") and not GameMoves.ALL.has(c)):
		var kit: Dictionary = tool.about(clip)
		if _plain(kit.merged({"keys": limits.moves({clip: _plain(kit.keys)})[clip]}, true)) != _plain(limits.all.games["run-shoot"].moves.get(clip, {})):
			other.append(clip)
	check(other.is_empty(), "and how he points is written as in the game Run and shoot %s" % other)


static func _plain(v: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(v))


func _looks_like_the_tested() -> void:
	var body := DrwBody.open("res://remi/heroes/body.gd")
	var worst := {}
	for clip: String in limits.table():
		var own := DrwMove.make(limits.kit_move(clip, limits.moves({clip: limits.table()[clip].keys})[clip]), body.poses(), body.moves())
		var tested := body.move(clip)
		var far := 0.0
		for i in tested.length:
			var a := DrwTake.at(body, tested, i)
			var b := DrwTake.at(body, own, i)
			for joint: String in ["pelvis", "neck", "head", "hand_n", "hand_f", "foot_n", "foot_f"]:
				far = maxf(far, a[joint].distance_to(b[joint]))
		worst[clip] = snappedf(far, 0.1)
	print("    farthest joint, px: ", worst)
	check(worst.keys().all(func(c: String) -> bool: return worst[c] <= FAR.get(c, 0.5)), "a move written in its few key poses looks like the tested one")


func _open(first: Dictionary = {}) -> void:
	game = load("res://game/main.tscn").instantiate()
	get_root().add_child(game)
	await steps(3)
	if not first.is_empty():
		await _choose(first)


func _choose(parts: Dictionary) -> void:
	var c: Dictionary = game.mine.duplicate(true)
	c.merge(parts, true)
	game.hear(JSON.stringify({"do": "choose", "choices": c}))
	await steps(2)


func _painted(most: int = 400) -> int:
	var n := 0
	while game._moves.left() > 0 and n < most:
		await steps(1)
		n += 1
	return n


func _keys(clip: String, change: Callable) -> Array:
	var keys: Array = limits.all.moves[clip].keys.duplicate(true)
	keys.map(change)
	return keys


func _heard(e: String) -> Array:
	return game.said.filter(func(w: Dictionary) -> bool: return w.e == e)


## What the painter of own moves holds for the hero who is played now.
func _look() -> Dictionary:
	return game._moves._looks[game._moves._look]


func _sheet() -> SprSheet:
	return SprSheet._open[RemiBridge.HERO_ART]


func _page_sees() -> void:
	game.said.clear()
	game.hear('{"do": "clip", "clip": "sword_1"}')
	await steps(8)
	var head: Dictionary = _heard("clip")[0]
	var cells := _heard("cell")
	var frames := 0
	for phase: String in _sheet().clips.sword_1:
		frames += _sheet().clips.sword_1[phase].size()
	check(cells.size() == frames and head.begins.size() == frames and not head.painting, "the page gets every picture of a move: %d" % frames)
	var data := Marshalls.base64_to_raw(cells[0].cell.data)
	check(data.size() == cells[0].cell.w * cells[0].cell.h * 4 and head.steps == 19.0, "each with its size and colours, and the steps of the whole move")
	check(head.begins[0] == 0.0 and head.begins.has(3.0) and head.begins.has(7.0), "and they come in the order in which they happen: wind-up, the blow at step 3, after it at step 7: %s" % [head.begins])


func _wears() -> void:
	var before: Dictionary = _sheet().clips.sword_1.duplicate(true)
	var strange := _keys("sword_1", func(k: Dictionary) -> void: k.pose.hand_n = [0.1, -0.95])
	game.said.clear()
	await _choose({"moves": {"sword_1": strange}})
	check(_sheet().clips.sword_1 == before, "while he paints, the hero keeps the move he has")
	var took := await _painted()
	var now: Dictionary = _sheet().clips.sword_1
	check(now != before and _heard("painted").size() == 1, "a changed pose is painted and worn, in %d frames of the game" % took)
	check(now.keys() == before.keys() and _plain(_sheet().steps.sword_1) == {"startup": 3.0, "active": 4.0, "recovery": 12.0}, "length and phases stay, so the rules do")
	var high: int = _sheet().texture.get_height()
	var tested_size: Vector2i = _look().image.get_size()            # a painted hero fills his sheet almost to the limit: then the new ones go beside
	check((now.active[0][1] >= tested_size.y or now.active[0][0] >= tested_size.x) and now.active[0][1] + now.active[0][3] <= high, "the new pictures lie below the tested ones, or beside them: %s of %s" % [now.active[0].slice(0, 2), tested_size])
	check(_heard("clip").size() >= 1 and _heard("clip")[-1].painting, "the page sees them come")
	var hand: Vector2 = _sheet().points("sword_1", "active", 0.0).hand
	var was: Vector2 = _tested("sword_1").hand
	check(hand.y < was.y - 8.0, "at the blow his hand is where it was pulled to: %s, not at %s" % [hand, was])


## Where everything is at the contact in the tested sheet.
func _tested(clip: String) -> Dictionary:
	var here: Dictionary = _look().tested[clip].marks.active[0]
	return {"hand": Vector2(here.hand[0], here.hand[1])}


func _back() -> void:
	var before: Dictionary = _look().tested.sword_1
	await _choose({"moves": {}})
	check(_sheet().clips.sword_1 == before.clips and _sheet().times.sword_1 == before.times and _sheet().ways.sword_1 == before.ways, "back to the tested move, exactly")
	check(_sheet().texture.get_height() == _look().image.get_height(), "and to the tested sheet")
	await _choose({"moves": {"sword_1": _keys("sword_1", func(k: Dictionary) -> void: k.pose.hand_n = [0.1, -0.95])}})
	check(game._moves.left() == 0 and _sheet().clips.sword_1 != before.clips, "what was painted once is there at once")


## Standing and running go round: also they are painted, and the run keeps its stride, so that no foot slides.
func _loops() -> void:
	var stride: float = _sheet().strides.run
	await _choose({"moves": {"run": _keys("run", func(k: Dictionary) -> void: k.pose.lean += 12.0), "idle": _keys("idle", func(k: Dictionary) -> void: k.pose.look = 20.0)}})
	var took := await _painted()
	check(_sheet().clips.run.loop.size() == 22 and _sheet().clips.idle.loop.size() == 12 and took >= 34, "a run and a stand are painted too: 34 pictures")
	check(is_equal_approx(_sheet().strides.run, stride), "the run keeps its stride")
	var own: Array = _look().own.keys()
	check(own == ["idle", "run", "start", "turn", "skid", "land_hard", "dash_end"], "who leans on them is painted anew too, after them: he starts into this run and stops into this stand %s" % [own])
	game.said.clear()
	await _choose({"moves": {}})
	check(_look().own.is_empty() and _heard("painted").is_empty(), "and all of them go back together")


func _other_hero() -> void:
	var high := _keys("sword_1", func(k: Dictionary) -> void: k.pose.hand_n = [0.1, -0.95])
	await _choose({"moves": {"sword_1": high}})
	await _choose({"hero": {"look": "tin", "main": "own", "second": "own"}})
	check(game._moves.left() == 1, "another hero has the own move too, painted on his body")
	await _painted()
	check(_sheet().points("sword_1", "active", 0.0).hand.y < -45.0, "and he does it")
	await _choose({"hero": {"look": "remi", "main": "own", "second": "own"}, "moves": {}})


func _poses() -> void:
	game.said.clear()
	game.hear(JSON.stringify({"do": "pose", "n": 7, "pose": limits.all.moves.sword_1.keys[3].pose, "paint": true}))
	var a: Dictionary = _heard("pose")[0]
	check(a.n == 7 and a.joints.has("upper_n") and a.cell.w > 20, "a pose is answered at once, with its joints and its picture")
	game.hear(JSON.stringify({"do": "pose", "n": 8, "clip": "run", "at": 4}))
	var b: Dictionary = _heard("pose")[1]
	check(b.n == 8 and b.pose.size() > 10 and not b.has("cell"), "and the pose that a move has at a step")


func _nonsense() -> void:
	game.said.clear()
	for line: String in ['{"do": "pose"}', '{"do": "pose", "pose": 5}', '{"do": "pose", "pose": {"hip": "x"}}', '{"do": "pose", "clip": "fly", "at": 2}', '{"do": "pose", "clip": "run", "at": "x"}', '{"do": "clip"}', '{"do": "clip", "clip": ["run"]}']:
		game.hear(line)
	await steps(3)
	check(_heard("pose").is_empty() and _heard("clip").is_empty(), "nonsense gets no answer and breaks nothing")
	await _choose({"moves": {"fly": [], "run": "fast", "jump": [{"at": 3}], "ko": [{"at": 5, "pose": {"lean": 5000, "hip": "x"}}]}})
	check(game.mine.moves.keys() == ["ko"] and game.mine.moves.ko[0].pose.lean < 200.0, "of broken moves only what is whole is taken")
	await _painted()
	check(_sheet().clips.ko.stun.size() > 0, "and even one single pose can be painted")
	await _choose({"moves": {}})


## Undo, another hero and another game come while he paints: what counts is what was chosen last, and nothing of the rest is worn.
func _on_the_way() -> void:
	var first := _keys("jump", func(k: Dictionary) -> void: k.pose.lean = 11.0)
	var second := _keys("jump", func(k: Dictionary) -> void: k.pose.lean = -23.0)
	var tested: Dictionary = _sheet().clips.jump.duplicate(true)
	await _choose({"moves": {"jump": first}})
	await steps(5)
	await _choose({"moves": {}})
	await steps(12)
	check(game._moves.left() == 0 and _sheet().clips.jump == tested, "undo while he paints: the tested move, and he paints no further")
	await _choose({"moves": {"jump": first}})
	await steps(5)
	await _choose({"moves": {"jump": second}, "hero": {"look": "nettle", "main": "own", "second": "own"}})
	await steps(5)
	await _choose({"moves": {"jump": second}, "hero": {"look": "remi", "main": "own", "second": "own"}})
	await _painted()
	var remi: Dictionary = _look()
	check(remi.own.keys() == ["jump"] and remi.own.jump.mark == RemiMoves._mark(game.mine.moves.jump) and _sheet().clips.jump != tested, "another hero and back: he wears the move that was chosen last")
	check(game._moves._looks["nettle.side-action"].own.is_empty(), "and the other one nothing half painted")
	await _choose({"moves": {}})


## No room is left below the tested pictures: then beside them. And if there is none at all, the tested move stays, and he says so once.
func _full() -> void:
	var sheet := _sheet()
	var tested: Dictionary = sheet.clips.duplicate(true)
	var base: Vector2i = _look().image.get_size()
	game._moves.high = base.y + 20
	await _choose({"moves": {"jump": _keys("jump", func(k: Dictionary) -> void: k.pose.lean = 9.0), "land": _keys("land", func(k: Dictionary) -> void: k.pose.lean = 9.0)}})
	await _painted()
	var all: Array = sheet.clips.jump.values() + sheet.clips.land.values()
	var beside: bool = all.all(func(frames: Array) -> bool: return frames.all(func(f: Array) -> bool: return f[0] >= base.x and f[0] + f[2] <= sheet.texture.get_width() and f[1] + f[3] <= sheet.texture.get_height()))
	check(beside and sheet.texture.get_height() <= game._moves.high and _heard("full").is_empty(), "no room below: the new pictures lie beside the tested ones %s" % sheet.texture.get_size())
	game._moves.high = 10
	game.said.clear()
	await _choose({"moves": {"jump": _keys("jump", func(k: Dictionary) -> void: k.pose.lean = 8.0), "land": _keys("land", func(k: Dictionary) -> void: k.pose.lean = 8.0), "apex": _keys("apex", func(k: Dictionary) -> void: k.pose.lean = 8.0)}})
	await _painted()
	check(_heard("full").size() == 3 and sheet.clips == tested, "no room at all: he says so once for each move, and the tested ones stay: %d" % _heard("full").size())
	await _choose({"moves": {}})
	check(sheet.clips == tested and game._moves.left() == 0 and _look().own.is_empty(), "and from there the way back is open too")
	game._moves.high = RemiMoves.HIGH


func _begins_with() -> void:
	game.queue_free()
	await steps(2)
	SprSheet._open.clear()
	await _open({"moves": {"run": _keys("run", func(k: Dictionary) -> void: k.pose.lean = -10.0)}})
	game.studio = false
	game.play()
	await steps(5)
	check(game._moves.slow, "out in the world he paints slowly while somebody plays")
	for by_page: bool in [false, true]:                # out of the zip, and with Play on the page
		game.studio = by_page
		game.said.clear()
		await _choose({"moves": {"run": _keys("run", func(k: Dictionary) -> void: k.pose.lean = -11.0 if by_page else -12.0)}})
		Input.action_press("act_right")
		await steps(20)
		var before: int = _cells()
		await steps(40)
		check(_cells() == before and game._moves.left() == 4, "no picture is painted while he runs, for each would make the game stand still")
		Input.action_release("act_right")
		Input.action_press("act_left")
		await steps(200)
		check(_cells() == before and absf(game.room.hero.vel.x) < 0.3, "nor while he pushes against a wall: a key is down")
		Input.action_release("act_left")
		await steps(120)
		check(game._moves.left() == 0, "as soon as he stands he paints on")
	var hp: int = game.room.hero.hp
	await steps(30)
	check(game.room.hero.hp == hp and game.mode == GameMain.Mode.PLAY, "and the game goes on")


func _cells() -> int:
	return game._moves._jobs[0].get("cells", []).size() if game._moves.left() > 0 else -1


func steps(n: int) -> void:
	for i in n:
		await physics_frame


## At the light he dances, in the tested pictures and in his own, and walks on as soon as somebody moves him.
func _dance() -> void:
	await _choose({"moves": {}})
	game.play()
	await steps(5)
	game.room.hero.place(game.room.goal)
	var n := 0
	while game.room.hero.state().clip != "cheer" and n < 200:
		n += 1
		await steps(1)
	check(game.mode == game.Mode.WON and n < 200, "at the light he dances (%d steps)" % n)
	var seen := {}
	for i in 100:
		seen[roundi(game.room.hero.state().t * 100)] = game.room.hero.state().phase
		await steps(1)
	check(seen.size() > 90 and seen.values().all(func(p: String) -> bool: return p == "loop"), "the whole dance, over and over")
	game.hear(JSON.stringify({"do": "glad"}))
	await steps(40)
	check(game.mode == game.Mode.PLAY and game.room.hero.state().clip == "cheer", "the page can ask for it too: %s %s %s" % [game.mode, game.room.hero.st, game.room.hero.state().clip])
	await _choose({"moves": {"cheer": _keys("cheer", func(k: Dictionary) -> void: k.pose.lean = 12.0)}})
	await _painted()
	check(game._moves.left() == 0 and game.room.hero.state().clip == "cheer", "a change of the dance is painted while he dances, nobody has to stop him")
	await _choose({"moves": {}})
	Input.action_press("act_right")
	await steps(8)
	Input.action_release("act_right")
	await steps(40)
	check(game.room.hero.state().clip == "idle", "and whoever moves him ends it: %s" % game.room.hero.state().clip)
	await _choose({"moves": {"cheer": _keys("cheer", func(k: Dictionary) -> void: k.pose.lean = -30.0)}})
	await _painted()
	check(_sheet().clips.cheer.loop.size() > 6 and game._moves.left() == 0, "a dance of one's own")


## How he points can be pulled too, where he has a gun; and in a game without one nothing of it is left.
func _points() -> void:
	game.queue_free()
	await steps(2)
	SprSheet._open.clear()
	await _open({"kind": "run-shoot"})
	var aim: Array = limits.table().aim_f.keys.duplicate(true)
	for k: Dictionary in aim:
		k.pose.lean = -40.0
	game.said.clear()
	await _choose({"moves": {"aim_f": aim}})
	await _painted(900)
	check(game._moves._looks[game._moves._look].own.has("aim_f"), "a pose of his with the gun is painted anew")
	game.hear(JSON.stringify({"do": "play"}))
	await steps(20)                                    # he lands first
	game.hear(JSON.stringify({"do": "press", "act": "attack", "down": true}))
	await steps(3)
	check(game.room.hero.state().clip == "aim_f", "and he wears it when he shoots: %s" % game.room.hero.state().clip)
	game.hear(JSON.stringify({"do": "press", "act": "attack", "down": false}))
	await _choose({"kind": "side-action"})
	check(game.mine.moves.is_empty() and not game._moves._looks[game._moves._look].own.has("aim_f"), "without a gun it is gone from the game")
	game.queue_free()
