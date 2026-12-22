extends RefCounted
## Plays Murmur Vale through its buttons only: it looks at the state of the game and gives the bits of the next step.
## It walks with the path finder of the map, talks, fights, sings, heals, trains and follows the story to its end.

const HEALERS: Dictionary = {"home": "gran", "lantern_house": "keeper", "windstair": "moll"}
const FRIENDS: int = 3       # how many wild friends the bot wants

var game: MurGame
var starter_place := Vector2i(5, 3)
var steps: int = 0
var log: Array[String] = []         # maps in the order they were entered
var battles: int = 0
var lost: int = 0
var healing: bool = false
var more: int = 0                   # levels added to its own plan after each defeat
var wish: Variant = null            # a goal set by hand: [map, place] to talk to, instead of the story
var _plan: Array[String] = []       # the way it is walking, kept from tile to tile
var _plan_for: Array = []           # [map, goal]
var _plan_at := Vector2i.ZERO
var _plan_age: int = 0
var _down: bool = false
var _was_battle: bool = false
var _picked: String = ""


func _init(g: MurGame) -> void:
	game = g


func one() -> void:
	steps += 1
	if game.world.map != null and (log.is_empty() or log[-1] != game.world.map.id) and game.mode == MurGame.Mode.WORLD:
		log.append(game.world.map.id)
	if game.battle != null and not _was_battle:
		battles += 1
	_was_battle = game.battle != null
	var before := game.battle
	game.step(bits())
	if before != null and game.battle == null and before.fight.winner == 1:
		lost += 1
		more += 1


## Presses a button for one step and lets it go for one.
func press(b: int) -> int:
	_down = not _down
	return b if _down else 0


## Moves a cursor to a line and takes it.
func to_line(at: int, wanted: int, fewer: int = MurPad.UP, more: int = MurPad.DOWN) -> int:
	return press(MurPad.A if at == wanted else (more if at < wanted else fewer))


func bits() -> int:
	if game._fade > 0:
		return 0
	if game.box.open:
		if not game.box.answers.is_empty() and game.box.typed():
			return to_line(game.box.at, _answer())
		return press(MurPad.A)
	if game.menu.open():
		return _menu()
	if game.mode == MurGame.Mode.TITLE:
		return to_line(game.title_at, game.title_lines().find("new"))
	if game.mode == MurGame.Mode.CREDITS:
		return 0
	if game.battle != null:
		return _battle()
	if game.story.running() or game.world.busy():
		return 0
	return _walk()


func _answer() -> int:
	if game.battle != null:
		var e: Dictionary = game.battle._now
		if e.get("id", "") == "learn_full":     # a new move goes in for the weakest one when it is stronger
			var b := game.team.party[e.to]
			var slot := _weakest(b)
			var better := _worth(b, e.move) > _worth(b, b.moves[slot].id)
			return (0 if better else 1) if game.box.answers.size() == 2 else slot
	return 0


func _worth(b: MonBeast, move: String) -> int:
	var m: Dictionary = game.book.rules.moves[move]
	return int(m.power) * (3 if m.type in b.types() else 2) + (55 if int(m.power) == 0 else 0)


func _weakest(b: MonBeast) -> int:
	var slot := 0
	for i in b.moves.size():
		if _worth(b, b.moves[i].id) < _worth(b, b.moves[slot].id):
			slot = i
	return slot


func _menu() -> int:
	var p := game.menu.top()
	if p.id == "team" and p.get("must", false):
		var n := MonAi.next_one(game.battle.fight, 0, 2)
		if p.at == n:
			return press(MurPad.A)
		return press(MurPad.DOWN)
	return press(MurPad.B)


func _battle() -> int:
	var b := game.battle
	if b.ask == "":
		return press(MurPad.A)
	var f := b.fight
	var foe := f.sides[1].beast()
	var sing: bool = f.soothe or (f.wild and game.team.party.size() < FRIENDS and game.team.count("reed") > 0 and foe.hp * 2 <= foe.max_hp())
	match b.ask:
		"main":
			var run := f.wild and not f.soothe and healing
			_picked = "run" if run else ("sing" if sing else "fight")
			var want := MurBattle.MAIN.find(_picked)
			if b.at.main == want:
				return press(MurPad.A)
			if b.at.main / 3 != want / 3:
				return press(MurPad.DOWN if want > b.at.main else MurPad.UP)
			return press(MurPad.RIGHT if want > b.at.main else MurPad.LEFT)
		"moves":
			var c := MonAi.choose(f, 0, 1)
			return to_line(b.at.moves, c.slot if c.do == "move" else 0) if _down == false else press(0)
		"songs":
			for i in b.options().size():
				if game.book.rules.songs[b.options()[i]] == f.mood:
					return to_line(b.at.songs, i)
		"reeds":
			return press(MurPad.A)
	return 0


# ---------------------------------------------------------------- where to go

func _health() -> float:
	var have := 0.0
	for b in game.team.party:
		have += float(b.hp) / b.max_hp()
	return have / maxi(1, game.team.party.size())


func mean_level() -> int:
	var all := 0
	for b in game.team.party:
		all += b.level
	return all / maxi(1, game.team.party.size())


## [map, place of somebody or something to talk to], or [map, "grass"] to train there
func goal() -> Array:
	if wish != null:
		return wish
	var f := game.flags
	if not f.has("asked"):
		return ["study", Vector2i(5, 2)]
	if not f.has("starter"):
		return ["study", starter_place]
	if f.has("done"):
		return ["belltop", Vector2i(8, 5)]
	if healing or _health() < 0.45 or game.team.party[0].hp * 4 < game.team.party[0].max_hp():
		healing = _health() < 0.99
		if healing:
			var best := "home"
			if f.has("found_way_lantern") or game.world.map.id in ["tinwick", "warden_hall", "windstair", "lantern_house", "belltop"]:
				best = "lantern_house"
			if game.world.map.id == "belltop" or (game.world.map.id == "windstair" and game.world.at.y < 12):
				best = "windstair"
			var p: Dictionary = {}
			for one_p: Dictionary in game.book.maps[best].d.people:
				if one_p.id == HEALERS[best]:
					p = one_p
			return [best, MonMap.place(p.at)]
	if not f.has("warden_note"):
		if mean_level() < 8 + mini(more, 3):
			return ["fennel_way", "grass"]
		return ["drip_hollow", "grass"] if mean_level() < 11 + more else ["warden_hall", Vector2i(6, 2)]
	if mean_level() < 15 + more and not f.has("wren_top_done"):
		return ["windstair", "grass"]
	return ["belltop", Vector2i(7, 5) if not f.has("wren_top_done") else game.book.maps.belltop.size / 2 if game.world.map.id != "belltop" else game.world.person("wren_top").at]


func _walk() -> int:
	var g := goal()
	var w := game.world
	if _plan_for == [w.map.id, g] and _plan_age < 60 and not _plan.is_empty():
		_plan_age += 1
		if w.at != _plan_at and w.at == w.map.step(_plan_at, _plan[0]).get("to", _plan_at):
			_plan_at = w.at
			_plan_age = 0
			_plan.pop_front()
		if w.at == _plan_at and not _plan.is_empty():
			return _bit(_plan[0]) | MurPad.B
	_plan_for = [w.map.id, g]
	_plan_at = w.at
	_plan_age = 0
	_plan = []
	var target := Vector2i.ZERO
	var talk := false
	if w.map.id != g[0]:
		target = _door_to(g[0])
	elif g[1] is String:
		target = _grass()
	else:
		target = g[1]
		talk = true
	var others := w.blocked()
	for find: Dictionary in w.map.d.get("finds", []):
		if not w.find_at(MonMap.place(find.at)).is_empty():
			others[MonMap.place(find.at)] = true
	if talk:
		var ahead: Vector2i = w.at + MonMap.DIRS[w.face]
		if ahead == target or (w.map.what(ahead).get("counter", false) and ahead + MonMap.DIRS[w.face] == target):
			return press(MurPad.A)
		var best: Array[String] = []
		var found := false
		for dir: String in MonMap.DIRS:
			for far: int in [1, 2]:
				var spot: Vector2i = target - MonMap.DIRS[dir] * far
				if far == 2 and not w.map.what(target - MonMap.DIRS[dir]).get("counter", false):
					continue
				if spot == w.at:
					return _bit(dir)       # turn towards it
				if w.map.solid(spot) or others.has(spot):
					continue
				var way := w.map.path(w.at, spot, others)
				if not way.is_empty() and (not found or way.size() < best.size()):
					best = way
					found = true
		_plan = best
		return _bit(best[0]) | MurPad.B if found else 0
	_plan = w.map.path(w.at, target, others)
	return _bit(_plan[0]) | MurPad.B if not _plan.is_empty() else 0


static func _bit(dir: String) -> int:
	return {"up": MurPad.UP, "down": MurPad.DOWN, "left": MurPad.LEFT, "right": MurPad.RIGHT}[dir]


func _grass() -> Vector2i:
	var w := game.world
	var reach := w.map.flood(w.at, w.blocked())
	var best := w.at
	var near := 9999
	for p: Vector2i in reach:
		if p != w.at and w.map.what(p).get("grass", false) and reach[p] < near:
			near = reach[p]
			best = p
	return best


## The first door on the way to another map.
func _door_to(id: String) -> Vector2i:
	var came := {game.world.map.id: ""}
	var todo: Array[String] = [game.world.map.id]
	while not todo.is_empty() and not came.has(id):
		var m: MonMap = game.book.maps[todo.pop_front()]
		for d: Dictionary in m.d.warps:
			if not came.has(d.to):
				came[d.to] = m.id
				todo.append(d.to)
	var next := id
	while came[next] != game.world.map.id:
		next = came[next]
	var others := game.world.blocked()
	for d: Dictionary in game.world.map.d.warps:
		if d.to == next and (MonMap.place(d.at) == game.world.at or not game.world.map.path(game.world.at, MonMap.place(d.at), others).is_empty()):
			return MonMap.place(d.at)
	return game.world.at
