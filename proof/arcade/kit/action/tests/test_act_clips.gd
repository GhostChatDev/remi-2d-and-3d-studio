extends TestKit
## The pictures of a hero: start, turn, skid, apex, land_hard and dash_end come and go in time, take nothing away from the hands,
## and a sheet that lacks them shows what stood there before.

const FLAT: Array = [
	"..............................", "..............................", "..............................", "..............................", "..............................", "..............................", "..............................",
	"..............................", "..............................", "..............................", "..............................", "...P..........................", "##############################"]
const R: int = ActInput.RIGHT
const L: int = ActInput.LEFT
const J: int = ActInput.JUMP
const OLD: Array[String] = ["idle", "run", "jump", "fall", "land", "dash", "hit_mid", "ko"]

var hero: ActHero
var map: ActMap
var script_: Array = []              # [[steps, buttons], ...]


func run() -> void:
	await frames(2)
	_names()
	await _come_and_go()
	await _old_sheet()
	await _take_nothing()
	await _skin()
	_clean()


func _clean() -> void:
	for n: Node in [hero, map]:
		if is_instance_valid(n):
			n.free()


func _setup(which: String = "blade") -> void:
	_clean()
	ActStep.reset()
	map = ActMap.make(FLAT)
	root.add_child(map)
	hero = ActHero.new()
	hero.set_feel(ActFeel.preset(which))
	root.add_child(hero)
	hero.place(map.spawn("P"))
	hero.control = _pressed
	script_ = []
	await frames(3)


func _pressed() -> int:
	while not script_.is_empty():
		script_[0][0] -= 1
		if script_[0][0] >= 0:
			return script_[0][1]
		script_.pop_front()
	return 0


## The clips one after the other: [clip, steps, first t, last t, phase].
func film(what: Array, for_steps: int) -> Array:
	script_ = what.duplicate(true)
	var out: Array = []
	for i in for_steps:
		await process_frame              # the step is done
		var s := hero.state()
		if out.is_empty() or out[-1][0] != s.clip:
			out.append([s.clip, 0, s.t, s.t, s.phase])
		out[-1][1] += 1
		out[-1][3] = s.t
		await physics_frame
	return out


func clips(f: Array) -> Array:
	return f.map(func(e: Array) -> String: return e[0])


func _names() -> void:
	var has := func(c: String) -> bool: return c in ["idle", "run", "jump"]
	var got := ["start", "turn", "skid", "dash_end", "apex", "fall", "land_hard", "dash", "roll", "idle", "slash_9"].map(func(c: String) -> String: return ActClips.known(c, has))
	check(got == ["run", "run", "run", "run", "jump", "jump", "idle", "run", "run", "idle", "slash_9"], "with idle, run and jump alone every name has its picture: %s" % [got])
	for clip: String in ActClips.INSTEAD:
		ActClips.known(clip, func(_c: String) -> bool: return false)     # a ring would never come back
	check(true, "no name leads back to itself")


func _come_and_go() -> void:
	await _setup()
	var f: Array = await film([[30, R], [20, L], [30, 0]], 80)
	check(clips(f) == ["start", "run", "turn", "run", "skid", "idle"], "run, turn, let go: %s" % [clips(f)])
	check(f[0][1] == 6 and f[2][1] == 8 and f[4][1] == 10, "for 6, 8 and 10 steps: %s" % [f.map(func(e: Array) -> int: return e[1])])
	check([0, 2, 4].all(func(i: int) -> bool: return f[i][2] == 0.0 and f[i][3] == 1.0 and f[i][4] == "active"), "each from t 0 to 1")
	near(f[1][2], 0.2, 0.08, "the run goes on where a run begins")
	near(f[3][2], 0.2, 0.08, "after a turn too")
	await _setup()
	f = await film([[2, R], [30, 0]], 30)
	check(not "skid" in clips(f), "a tap is no skid: %s" % [clips(f)])
	f = await film([[24, J], [40, 0]], 64)
	check(clips(f) == ["jump", "apex", "fall", "land", "idle"], "a jump: %s" % [clips(f)])
	var top: Array = f.filter(func(e: Array) -> bool: return e[0] == "apex")[0]
	check(top[1] >= 6 and top[1] <= 12 and top[2] < 0.15 and top[3] > 0.85, "its top lasts %d steps, t %.2f to %.2f" % [top[1], top[2], top[3]])
	hero.place(hero.position - Vector2(0, 20))
	hero.go("air")
	f = await film([], 30)
	check(not "apex" in clips(f), "who only steps off an edge has no top: %s" % [clips(f)])
	f = await film([[2, ActInput.DASH], [60, 0]], 50)
	check(clips(f) == ["dash", "dash_end", "idle"], "a dash: %s" % [clips(f)])
	for spec: Array in [[1.5, "land"], [3.0, "land_hard"]]:
		await _setup()
		hero.place(hero.position - Vector2(0, spec[0] * 26))
		hero.go("air")
		f = await film([], 70)
		check(clips(f) == ["fall", spec[1], "idle"], "down from %.1f body heights: %s" % [spec[0], clips(f)])
	await _setup()
	hero.take({"damage": 1})
	check(hero.state().clip == "hurt" and hero.state().phase == "stun", "hurt")


## The pictures of the games that exist stay as they are.
func _old_sheet() -> void:
	await _setup()
	hero.has_clip = func(c: String) -> bool: return c in OLD
	var f: Array = await film([[30, R], [20, L], [16, 0], [30, J], [30, 0], [3, ActInput.DASH], [40, 0]], 170)
	check(clips(f).all(func(c: String) -> bool: return c in OLD), "an old sheet is never asked for a new picture: %s" % [clips(f)])
	hero.take({"damage": 1})
	check(hero.state().clip == "hit_mid", "and shows its old one when he is hurt")


## Every button works in every step of the new pictures.
func _take_nothing() -> void:
	var late: Array[String] = []
	for spec: Array in [["start", [[20, R]], 0], ["turn", [[20, R], [30, L]], 20], ["skid", [[20, R], [20, 0]], 20], ["land_hard", [], 0]]:
		for wait: int in [1, 3, 5]:
			for b: Array in [[J, "air"], [ActInput.DASH, "dash"], [ActInput.ATTACK, "attack"]]:
				await _setup()
				if spec[0] == "land_hard":
					hero.place(hero.position - Vector2(0, 100))
					hero.go("air")
				script_ = spec[1].duplicate(true)
				for i in 200:
					await physics_frame
					await process_frame
					if hero.state().clip == spec[0]:
						break
				await frames(wait - 1)
				await process_frame
				script_ = [[2, b[0]]]
				await frames(1)
				await process_frame
				if hero.st != b[1]:
					late.append("%s step %d: %s, not %s" % [spec[0], wait, hero.st, b[1]])
	check(late.is_empty(), "jump, dash and blow leave start, turn, skid and land_hard in the step of the press: %s" % [late])
	await _setup()
	hero.place(hero.position - Vector2(0, 100))
	hero.go("air")
	script_ = [[80, R]]
	while not hero.on_floor:
		await frames(1)
	var x := hero.position.x
	await frames(10)
	near(hero.position.x - x, 20.0, 1.0, "nor does a deep fall cost a px of the run")


## A skin that knows its clips is asked by itself.
func _skin() -> void:
	await _setup()
	var made := GDScript.new()
	made.source_code = "extends Node2D\nfunc has_clip(clip: String) -> bool:\n\treturn clip == \"skid\"\n"
	made.reload()
	hero.set_skin(made.new())
	check(hero.shows("skid") and not hero.shows("turn"), "a skin with has_clip() says itself what it has")
