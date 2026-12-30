class_name TduWins
extends RefCounted
## Whoever wins shows it, each in his own way: down once, up at once, and hold it. A picture only, like the rag doll (tdu_doll.gd): it lays its pose over what he does through skin.take.
##   win = TduWins.new(fighter)       when the other one lies still
##   win.step()                       in every step of the rules; true in the step of the great moment (`AT`): light, coins, ice, sound
## Hands are counted from the middle of his chest in body heights, ahead and up; a word that is not named stays as he stands.

const AT: int = 17                         ## the step in which he is up
const POSES: Dictionary = {
	"water": [[0, {}], [11, {"hips": -0.07, "bend": 16.0, "nod": 12.0, "hand_r": [0.10, -0.16, 0.10], "hand_l": [0.06, -0.14, -0.10], "both": 0.0}],
		[AT, {"hips": 0.02, "bend": -9.0, "nod": -12.0, "hand_l": [0.20, 0.42, -0.12], "hand_r": [-0.20, 0.10, 0.14], "both": 0.0}], [24, {"hips": 0.0, "bend": -5.0, "nod": -8.0, "hand_l": [0.17, 0.37, -0.12], "hand_r": [0.0, -0.17, 0.13], "both": 0.0}]],
	"coin": [[0, {}], [11, {"hips": -0.05, "bend": 9.0, "nod": 14.0, "hand_l": [0.20, -0.18, -0.06], "both": 0.0, "aim": 80.0}],
		[AT, {"hips": 0.01, "bend": -7.0, "nod": -16.0, "hand_l": [0.24, 0.12, -0.06], "both": 0.0, "aim": 86.0}], [24, {"bend": -4.0, "nod": -20.0, "hand_l": [0.22, 0.02, -0.06], "both": 0.0, "aim": 88.0}]],
	"flame": [[0, {}], [12, {"hips": -0.06, "bend": 12.0, "nod": 10.0, "hand_r": [0.14, -0.12, 0.10], "aim": 60.0, "both": 0.0}],
		[AT, {"hips": 0.02, "bend": -8.0, "nod": -10.0, "hand_r": [0.30, 0.26, 0.10], "aim": 84.0, "both": 0.0, "hand_l": [-0.12, -0.20, -0.10]}], [24, {"bend": -5.0, "nod": -7.0, "hand_r": [0.29, 0.21, 0.10], "aim": 82.0, "both": 0.0, "hand_l": [-0.10, -0.20, -0.10]}]],
	"bait": [[0, {}], [12, {"hips": -0.08, "bend": 18.0, "nod": 6.0, "hand_r": [0.20, -0.14, 0.10], "aim": 10.0, "both": 0.0}],
		[AT, {"hips": 0.01, "bend": -14.0, "nod": -8.0, "hand_r": [0.02, 0.30, 0.10], "aim": 128.0, "both": 0.0, "hand_l": [0.16, 0.02, -0.10]}], [24, {"bend": -8.0, "nod": -5.0, "hand_r": [0.04, 0.24, 0.10], "aim": 118.0, "both": 0.0, "hand_l": [0.14, -0.04, -0.10]}]]}

var f: TduFighter
var clock: int = 0
var word: String                          ## of POSES: his matter, or the word `wins` in his entry; "dance" is a move of the figure
var coin: Vector2 = Vector2.INF            ## the Toll Keeper's, px of the world
var _was: PntTake


func _init(of: TduFighter) -> void:
	f = of
	word = f.one.get("wins", f.one.matter)
	word = word if POSES.has(word) or word == "dance" else "flame"
	if word == "dance":                        # the figure has one of its own
		f.skin_.play("win")
	else:
		_was = f.skin_.take
		var t := Lays.new()
		t.win = self
		f.skin_.take = t
	f.skin_.mood = "" if f.one.get("boss", false) else "glad"


func ends() -> void:
	if f.skin_ != null:
		if _was != null:
			f.skin_.take = _was
		f.skin_.play("")
		f.skin_.mood = ""


func step() -> bool:
	clock += 1
	if word == "coin" and clock >= AT:      # up it goes, turning, and back into his hand
		var t := float((clock - AT) % 46)
		var hand := f.position + Vector2(f.facing * 0.27, -0.76) * f.skin_.tall
		coin = hand + Vector2(0, -(20.0 * t - 0.435 * t * t))
	return clock == AT


## The numbers of this moment: quick up, a little too far, and still.
func words() -> Dictionary:
	var keys: Array = POSES[word]
	var a: Array = keys[0]
	var b: Array = keys[-1]
	for i in keys.size() - 1:
		if clock < int(keys[i + 1][0]):
			a = keys[i]
			b = keys[i + 1]
			break
	if clock >= int(keys[-1][0]):
		a = b
	var k := 1.0 if a == b else clampf(float(clock - int(a[0])) / (int(b[0]) - int(a[0])), 0.0, 1.0)
	k = 1.0 - pow(1.0 - k, 2.4)
	return {"from": a[1], "to": b[1], "k": k}


class Lays extends PntTake:
	var win: TduWins

	func hit(_way: float, _high: float, _up: float, _weight: int) -> void:
		pass

	func lay(p: PackedFloat32Array, _running: bool) -> void:
		var w := win.words()
		var names := {}
		for word: String in w.from:
			names[word] = true
		for word: String in w.to:
			names[word] = true
		for word: String in names:
			var n: int = PntPose.at[word]
			if word.begins_with("hand"):
				var here := Vector3(p[n], p[n + 1], p[n + 2])
				var at := _vec(w.from.get(word), here).lerp(_vec(w.to.get(word), here), w.k)
				p[n] = at.x
				p[n + 1] = at.y
				p[n + 2] = at.z
			elif word == "hips":
				p[n + 1] += lerpf(w.from.get(word, 0.0), w.to.get(word, 0.0), w.k)
			else:
				p[n] = lerpf(w.from.get(word, p[n]), w.to.get(word, p[n]), w.k)

	func _vec(a: Variant, or_: Vector3) -> Vector3:
		return or_ if a == null else Vector3(a[0], a[1], a[2])
