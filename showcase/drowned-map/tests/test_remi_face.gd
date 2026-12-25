extends TestKit
## What the eye sees: in no move and in no pair of moves that may cut into one another does the pencil hide an eye or his mouth, but for the few pictures of the contact itself.
##   say=1 tells each picture;  only=tip,tip+hurt  looks at these alone;  part=1 (to 4): all moves come in four parts, one alone is as much as a test may last
## Needs the kits action, combo, paint, feel and the scripts of the game. No screen.

const TILE: int = 64
const R := ActInput.RIGHT
const L := ActInput.LEFT
const UP := ActInput.UP
const D := ActInput.DOWN
const A := ActInput.ATTACK
const J := ActInput.JUMP
const ROLL := ActInput.DASH
const WHIRL := ActInput.SPECIAL
const LICK := ActInput.AIM
const PARTS: int = 4                       # part=1 to part=4: a quarter each
const HAND_FREE: float = 0.055             # his palm from the middle of an eye, body heights
const HAND_MOST: int = 1                   # pictures in a whole move
const TURNS_MORE: int = 25                 # degrees a picture
const HIDES: float = 0.012                 # so much of the edge of an eye may be hidden: 3 px
## name -> [[buttons, steps], ...];  -1 steps: until the next blow may come
const MOVES: Dictionary = {
	"idle": [[0, 60]], "run": [[R, 70], [0, 50]], "turn": [[R, 34], [L, 30], [R, 30], [0, 40]], "about": [[0, 6], [L, 24], [0, 30]], "leap": [[J, 16], [0, 60]], "runleap": [[R, 24], [R | J, 16], [R, 34], [0, 20]],
	"roll": [[ROLL | R, 3], [0, 40]], "squat": [[D, 30], [0, 20]],
	"tip": [[A, 2], [0, 60]], "four": [[A, 2], [0, -1], [A, 2], [0, -1], [A, 2], [0, -1], [A, 2], [0, 70]], "swing": [[A, 2], [0, -1], [A, 2], [0, 60]], "eraser": [[A, 2], [0, -1], [A, 2], [0, -1], [A, 2], [0, 60]],
	"cross": [[A, 2], [0, -1], [A, 2], [0, -1], [0, 13], [A, 2], [0, 70]], "upstroke": [[UP | A, 2], [0, 60]], "upstroke_after": [[UP | A, 10], [J, 40], [0, 40]], "underline": [[D | A, 2], [0, 60]],
	"runtip": [[R, 40], [R | A, 2], [0, 70]], "runtwo": [[R, 40], [R | A, 2], [0, -1], [A, 2], [0, 60]], "whirl": [[WHIRL, 60], [0, 60]], "runwhirl": [[R, 40], [R | WHIRL, 60], [0, 60]],
	"round": [[J, 12], [0, 3], [A, 2], [0, 60]], "airone": [[J, 16], [A, 2], [0, 70]], "airrow": [[J, 14], [A, 2], [0, -1], [A, 2], [0, -1], [A, 2], [0, -1], [A, 2], [0, 60]], "airlift": [[J, 14], [UP | A, 2], [0, 60]],
	"dive": [[J, 14], [D | A, 2], [0, 60]], "pond": [[J, 12], [0, 8], [J, 12], [0, 60]], "wheel": [[J | R, 12], [R, 8], [J | R, 12], [R, 8], [A | R, 3], [R, 36], [0, 40]],
	"rotor": [[J | R, 12], [R, 8], [J | R, 12], [A | R, 60], [A | L, 40], [0, 60]], "rotorwheel": [[J | R, 12], [R, 8], [J | R, 12], [A | R, 40], [R, 2], [A | R, 3], [R, 50], [0, 30]],
	"rotordive": [[J | R, 12], [R, 8], [J | R, 12], [A | R, 40], [D | A, 2], [0, 60]], "wheeldive": [[J | R, 12], [R, 8], [J | R, 12], [0, 3], [A, 3], [0, 14], [D | A, 6], [0, 60]],
	"talk": [["talk", 1], [0, 200], ["hush", 1], [0, 40]], "beaten": [["kill", 1], [0, 80]], "thrown": [["throw", 1], [0, 130]],
	"act_drink": [["act drink", 1], [0, 170]], "act_shake": [["act shake", 1], [0, 110]], "act_listen": [["act listen", 1], [0, 90], [R, 30], [0, 40]], "act_lamp_up": [["act lamp_up", 1], [0, 60], [R, 30], [0, 40]], "act_sleep": [["act sleep", 1], [0, 110], [R, 40], [0, 40]],
	"act_staff": [["act staff", 1], [0, 140]], "act_staff_run": [["act staff", 1], [0, 30], [R, 30], [0, 40]], "act_staff_hit": [["act staff", 1], [0, 52], [A, 2], [0, 40]],
	"act_laugh": [["act laugh", 1], [0, 120]], "act_yawn": [["act yawn", 1], [0, 170]], "act_fly": [["act fly", 1], [0, 210]], "act_light_lamp": [["act light_lamp", 1], [0, 170]],
	"hits_four": [["foes", 1], [0, 8], [A, 2], [0, -1], [A, 2], [0, -1], [A, 2], [0, -1], [A, 2], [0, 70]], "hits_cross": [["foes", 1], [0, 8], [A, 2], [0, -1], [A, 2], [0, -1], [0, 13], [A, 2], [0, 70]], "hits_up": [["foes", 1], [0, 8], [UP | A, 2], [0, 60]],
	"hits_back": [["foes", 1], [0, 8], [L, 3], [L | A, 2], [0, -1], [A, 2], [0, -1], [0, 13], [A, 2], [0, 70]], "hits_under": [["foes", 1], [0, 8], [D | A, 2], [0, 60]], "hits_whirl": [["foes", 1], [0, 8], [WHIRL, 60], [0, 60]],
}
## what cuts into another one
const CUTS: Dictionary = {"run": [[R, 30]], "back": [[L, 30]], "leap": [[J, 10]], "roll": [[ROLL | R, 3], [0, 30]], "tip": [[A, 2], [0, 30]], "up": [[UP | A, 2], [0, 30]], "down": [[D | A, 2], [0, 30]], "whirl": [[WHIRL, 24], [0, 40]],
	"hurt": [["hurt", 1], [0, 40]], "low": [["low", 1], [0, 40]], "throw": [["throw", 1], [0, 90]]}
const INTO: Array[String] = ["run", "leap", "roll", "tip", "swing", "eraser", "four", "cross", "upstroke", "underline", "whirl", "round", "airrow", "dive", "pond", "wheel", "rotor"]
const WHEN: Array[int] = [6, 16, 30]

var bits: int = 0
var scene: CmbScene
var hero: RemiHero
var skin: PntFrogSkin
var solve: PntFrogSolve
var moves: PntFrogMoves
var words: Dictionary = {}
var log_: Array[String] = []


func run() -> void:
	for a in OS.get_cmdline_user_args():
		words[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var home := (get_script() as Script).resource_path.get_base_dir().get_base_dir()
	var stage := Node2D.new()
	root.add_child(stage)
	scene = CmbScene.make(stage, ActMap.make((range(16).map(func(_i: int) -> String: return ".".repeat(300)) as Array) + ["#".repeat(300)], TILE), {"feel": false, "camera": false, "hero": RemiHero.new(), "list": CmbList.open(home + "/data/hero.json")})
	hero = scene.hero
	hero.control = func() -> int: return bits
	skin = PntSkin.wear(hero, home + "/art/remi") as PntFrogSkin
	solve = skin.body.solve as PntFrogSolve
	moves = skin.moves as PntFrogMoves
	for name: String in MOVES:
		if int(words.get("part", "0")) <= 1:
			await _one(name, MOVES[name], [])
	var part := int(words.get("part", "0"))          # one part of the pairs: all of them are more than one test may last
	for i in INTO.size():
		var name := INTO[i]
		if part > 0 and i % PARTS != part - 1:
			continue
		for cut: String in CUTS:
			for at in WHEN:
				await _one("%s+%s@%d" % [name, cut, at], MOVES[name], CUTS[cut], at)
	scene.world.free()


func _one(name: String, first: Array, then: Array, cut: int = -1) -> void:
	if words.has("only") and not Array(String(words.only).split(",")).any(func(w: String) -> bool: return name == w or w.ends_with("*") and name.begins_with(w.trim_suffix("*"))):
		return
	bits = 0
	moves.play("")
	skin.talk(false)
	hero.go("stand")
	hero.hp = hero.feel.max_hp
	hero.hurt.safe = 0
	hero.spin.meter = hero.spin.numbers.meter
	hero.place(Vector2(9600, 1024))
	hero.facing = 1
	hero.vel = Vector2.ZERO
	await frames(16)
	log_.clear()
	var n := 0
	var bad := 0
	var worst := ""
	var jerk := 0.0
	var jerk_at := ""
	var jolt := 0.0
	var jolt_at := ""
	var was_way := solve.weapon_way
	var was_by := Vector3.ZERO
	var was_body := solve.turn[skin.fig.id.chest].orthonormalized()
	var was_leans := 0.0
	var was_facing := hero.facing
	var hands := 0
	var where := ""
	var rows := first.duplicate(true)
	var t := 0
	var cuts := cut >= 0
	while not rows.is_empty() and n < 300:
		if cuts and n == cut:
			rows = then.duplicate(true)
			t = 0
			cuts = false
		var now: Array = rows[0]
		if now[1] == -1 and (hero.st == "attack" and hero.attack.allows("next", hero.t + 1, false) or t > 60) or int(now[1]) >= 0 and t >= int(now[1]):
			rows.pop_front()
			t = 0
			continue
		bits = now[0] if now[0] is int else 0
		if t == 0 and now[0] is String:
			_does(now[0])
		t += 1
		await physics_frame
		n += 1
		var hidden := PntFrogHold.covers(solve, HIDES)
		for side: String in ["l", "r"]:            # nor may his own hands
			var palm := solve._palm(side)
			for one: Array in PntFrogHold.face(solve):
				if String(one[0]).begins_with("eye") and palm.z > one[3] and moves.ring < 0.0 and (PntSolve.seen(palm) * Vector2(1, -1)).distance_to(one[1]) < HAND_FREE:
					hands += 1
					where += " %d %s;" % [n, one[0]]
		if not hidden.is_empty() and not _strikes():
			bad += 1
			worst += " %d %s%s %s;" % [n, moves.blow if moves.blow != "" else moves.clip, "." + moves._phase if moves.blow != "" else "", hidden]
		var by := was_way.cross(solve.weapon_way).normalized() * rad_to_deg(was_way.angle_to(solve.weapon_way)) if was_way != Vector3.ZERO else Vector3.ZERO
		var body := solve.turn[skin.fig.id.chest].orthonormalized()
		var leans := rad_to_deg((was_body.inverse() * body).get_rotation_quaternion().get_angle())
		if n > 2 and hero.facing == was_facing:
			var more := by.length() - was_by.length() if by.dot(was_by) > 0.0 else by.length()
			if more > jerk and not _strikes_now():
				jerk = more
				jerk_at = "%d %s%s" % [n, moves.blow if moves.blow != "" else moves.clip, "." + moves._phase if moves.blow != "" else ""]
			if leans - was_leans > jolt and moves.ring < 0.0:
				jolt = leans - was_leans
				jolt_at = "%d %s%s" % [n, moves.blow if moves.blow != "" else moves.clip, "." + moves._phase if moves.blow != "" else ""]
		was_by = by if hero.facing == was_facing else Vector3.ZERO
		was_way = solve.weapon_way
		was_leans = leans
		was_body = body
		was_facing = hero.facing
		if words.has("say"):
			print("%3d %s %s %s %s way %.2v hand %.2v slide %.2f tumble %.0f round %.0f by %.0f %s %s" % [n, hero.st, moves.clip, moves.blow, moves._phase, solve.weapon_way, solve.held, solve._slides, moves._last[PntPose.TUMBLE], moves._last[PntPose.ROUND], leans, hidden, PntFrogHold.pokes(solve, 0.006)])
	for f: CmbFoe in CmbFoe.all.duplicate():
		f.free()
	check(jerk <= TURNS_MORE, "%s: the pencil never turns %d degrees more than a picture before: %d at %s" % [name, TURNS_MORE, jerk, jerk_at])
	check(jolt <= TURNS_MORE, "%s: nor does his body: %d at %s" % [name, jolt, jolt_at])
	check(hands <= HAND_MOST, "%s: his hands are not before his eyes: %d%s" % [name, hands, where.left(120)])
	check(bad == 0, "%s: his face is free%s" % [name, "" if bad == 0 else ", but not in %d pictures:%s" % [bad, worst.left(260)]])


## The contact itself: here the pencil may be anywhere. And in his compass he flies round behind it: there it stands between him and us for a moment, as a pole does.
func _strikes() -> bool:
	return moves.ring >= 0.0 or moves.blow != "" and moves._phase == "active" and not moves.blow in ["whirligig", "pencil_wheel", "gather", "spin"]


## He throws it: this is as quick as it can be.
func _strikes_now() -> bool:
	return moves.blow != "" and (moves._phase in ["startup", "active"] or moves.ring >= 0.0 or moves.blow == "whirligig")


func _does(what: String) -> void:
	if what.begins_with("act "):
		skin.play(what.trim_prefix("act "))
	match what:
		"foes":
			for x: float in [-235.0, 235.0, 330.0]:
				scene.foe("dummy", hero.position + Vector2(x, 0), {"patience": 999})
		"talk": skin.talk(true)
		"hush": skin.talk(false)
		"kill": hero.hp = 1; _hit(4, 0.6)
		"throw": _hit(3, 0.6)
		"hurt": _hit(1, 0.8)
		"low": _hit(2, 0.4)


func _hit(weight: int, high: float) -> void:
	hero.hurt.safe = 0
	hero.take({"damage": 2, "weight": weight, "dir": -hero.facing, "at": hero.position - Vector2(0, high * 240.0), "push": Vector2(-hero.facing, -0.2), "kind": "blow"})
