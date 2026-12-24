extends "test_remi_face.gd"
## The one rule for pencil, hands and face, in all moves of test_remi_face and all pairs of them, whatever he does: outside of a blow
##   his hands go HAND_GOES px a picture at most, seen from his hips;
##   his far hand stays on its side of the near one, as long as it holds the pencil;
##   and the pencil does not cross an eye or his mouth between one picture and the next either.
## NOT KEPT YET outside of the duel. This test is a record of what is open, not a proof: green means "no worse than on the day it was written". OPEN holds those numbers for each part.
## Mend moves and lower them, never raise them. With strict=1 every move has to keep the rule, and it is red. The duel itself is strict in test_remi_duel.
## Words as in test_remi_face: say=1, only=tip, part=1 (to 4).  sum=1 tells only the worst of each, for the builder.

const HAND_GOES: float = 12.0              # px a picture
const LOST: float = 0.6                    # px of rounding
const BETWEEN: int = 4                     # places looked at between two pictures
const DEEP_IN: float = 0.020               # so much of the edge of an eye may be brushed on the way: 5 px
## Here his whole body flies, turns over or is thrown: the hands go with it.
const FLIES: Array[String] = ["roll", "launched", "beetle", "up", "ko", "gather", "pencil_wheel", "whirligig", "round", "spin"]

## part -> [moves and pairs that break any of the three, pictures in which the pencil crosses his face on the way]
const OPEN: Array = [[201, 143], [118, 137], [110, 84], [121, 84]]

var least_room: int = 0
var breaks: int = 0
var crossings: int = 0


func run() -> void:
	await super()
	if words.has("sum") or words.has("strict") or words.has("only"):
		return
	var most := Vector2i.ZERO
	for i in OPEN.size():
		if not words.has("part") or int(words.part) == i + 1:
			most += Vector2i(OPEN[i][0], OPEN[i][1])
	print("OPEN: %d moves and pairs break the rule, the pencil crosses his face in %d pictures" % [breaks, crossings])
	check(breaks <= most.x, "no more moves break the one rule than before: %d of %d" % [breaks, most.x])
	check(crossings <= most.y, "nor do more pictures: %d of %d" % [crossings, most.y])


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
	await frames(70)
	var n := 0
	var t := 0
	var rows := first.duplicate(true)
	var cuts := cut >= 0
	var was := _seen()
	var far := {"l": 0.0, "r": 0.0}
	var where := {"l": "", "r": ""}
	var times := {"l": 0, "r": 0}
	var over := ""
	var crossed := 0
	var swapped := ""
	var calm_for := 0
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
		var is_ := _seen()
		var free: bool = not is_.strikes and not was.strikes and is_.facing == was.facing
		calm_for = calm_for + 1 if free else 0
		var here := "%d %s%s" % [n, moves.blow if moves.blow != "" else moves.clip, "." + moves._phase if moves.blow != "" else ""]
		if free:
			for side: String in ["l", "r"]:
				var by: float = ((is_[side] as Vector2) - (was[side] as Vector2)).length()
				if by > HAND_GOES + LOST:
					times[side] += 1
				if by > far[side]:
					far[side] = by
					where[side] = here
			if is_.holds and was.holds and is_.side * was.side < 0.0:
				swapped += here + "; "
			var got := _between(was, is_)
			if not got.is_empty():
				crossed += 1
				over += " %s %s;" % [here, got]
			if words.has("say"):
				print("%s l %.0f r %.0f %s %s" % [here, ((is_.l as Vector2) - (was.l as Vector2)).length(), ((is_.r as Vector2) - (was.r as Vector2)).length(), "" if is_.holds else "free", got])
		elif words.has("say"):
			print("%s strikes" % here)
		was = is_
	for f: CmbFoe in CmbFoe.all.duplicate():
		f.free()
	if words.has("sum"):
		if maxf(far.l, far.r) > HAND_GOES + LOST or crossed > 0 or swapped != "":
			print("%-22s near %4.0f x%-3d %-26s far %4.0f x%-3d %-26s over %d %s%s" % [name, far.r, times.r, where.r, far.l, times.l, where.l, crossed, over.left(90), " SWAP " + swapped.left(40) if swapped != "" else ""])
		check(true, name)
		return
	if maxf(far.l, far.r) > HAND_GOES + LOST or crossed > 0 or swapped != "":
		breaks += 1
	crossings += crossed
	if not words.has("strict") and not words.has("only"):
		return
	check(maxf(far.l, far.r) <= HAND_GOES + LOST, "%s: his hands go %.0f px a picture at most: near one %.1f at %s, far one %.1f at %s" % [name, HAND_GOES, far.r, where.r, far.l, where.l])
	check(crossed == 0, "%s: nor does the pencil cross his face from one picture to the next: %d, %s" % [name, crossed, over.left(200)])
	check(swapped == "", "%s: his far hand keeps its side of the shaft: %s" % [name, swapped.left(120)])


## What is needed of one picture.
func _seen() -> Dictionary:
	var w: int = skin.fig.id.weapon
	var ends := skin.fig.weapon_ends() * solve.size[w]
	var hips := PntSolve.seen(solve.spot[skin.fig.id.hips])
	var on := {}
	for s: String in ["l", "r"]:
		on[s] = (solve._palm(s) - solve.spot[w]).dot(solve.weapon_way)
	return {"l": (PntSolve.seen(solve._palm("l")) - hips) * 240.0, "r": (PntSolve.seen(solve._palm("r")) - hips) * 240.0, "a": solve.spot[w] + solve.weapon_way * ends.x, "b": solve.spot[w] + solve.weapon_way * ends.y,
		"face": PntFrogHold.face(solve), "facing": hero.facing, "side": on.l - on.r, "holds": not solve._free and solve.pins.is_empty() and solve.slung <= 0.0 and solve.loose == Vector3.INF, "strikes": _strikes_now() or moves.blow != "" and not moves.homing or moves.clip in FLIES or moves.blow in FLIES or moves.whirl.left >= 0 and moves._last[PntPose.ROUND] != 0.0}


## On the way from one picture to the next: what of his face the shaft crosses.
func _between(was: Dictionary, is_: Dictionary) -> Dictionary:
	var out := {}
	for k in range(1, BETWEEN + 1):
		var u := float(k) / BETWEEN
		var face_ := []
		for one: Array in is_.face:
			for old: Array in was.face:
				if old[0] == one[0]:
					face_.append([one[0], (old[1] as Vector2).lerp(one[1], u), one[2], lerpf(old[3], one[3], u)])
		var got := PntFrogHold.hides(face_, (was.a as Vector3).lerp(is_.a, u), (was.b as Vector3).lerp(is_.b, u), DEEP_IN if k < BETWEEN else HIDES)
		for word: String in got:
			out[word] = maxf(out.get(word, 0.0), got[word])
	return out
