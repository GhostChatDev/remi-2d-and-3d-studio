class_name RunCaptive
extends ActBody
## A musician of the band, tied up by the Hush. Free one with a shot or the knife: it plays a few bars, throws you
## something and marches off. Everyone you free plays along in the parade at the end.

signal freed(who: RunCaptive)

const KINDS: Array[String] = ["tuba", "trumpet", "drum"]
const PLAY_STEPS: int = 96
const SHOUTS: Array[String] = ["MMPF!", "MMMH!", "MPF?"]

var kind: String = "tuba"
var gift: String = "note_big"
var st: String = "tied"
var t: int = 0
var hurt: ActBox


static func tie(into: Node, id: String, feet: Vector2, with: String) -> RunCaptive:
	var c := RunCaptive.new()
	c.kind = id
	c.gift = with
	c.size = Vector2i(16, 26)
	c.z_index = 4
	c.facing = -1
	into.add_child(c)
	c.place(feet)
	return c


func _init() -> void:
	super()
	hurt = ActBox.make(self, ActBox.NEUTRAL, take)
	add_child(hurt)


func take(hit: Dictionary) -> String:
	if st != "tied" or not is_instance_valid(hit.get("from")) or not (hit.from is RunHero or hit.from is RunWalker):
		return "miss"
	st = "play"
	t = 0
	hurt.on = false
	for i in 2:
		RunFx.toss("rope", 0, middle(), Vector2(-1.5 + 3 * i, -2.6))
	SndBox.play("run_band_" + kind, position, 0.0)
	RunFx.say(self, "OOM-PAH!" if kind == "tuba" else ("TA-DAA!" if kind == "trumpet" else "RA-TA-TA!"), 70)
	freed.emit(self)
	return "hit"


func _physics_process(_delta: float) -> void:
	if not ActStep.running():
		return
	t += 1
	vel.y = minf(vel.y + 0.25, 5.0)
	vel.x = 1.5 if st == "leave" else 0.0
	if st == "leave":
		facing = 1
	move(vel)
	match st:
		"tied":
			if t % 260 == 120 and ActWorld.view().has_point(Vector2i(position)):
				RunFx.say(self, SHOUTS[t / 260 % 3], 50, 32)
		"play":
			if t % 16 == 6:
				RunFx.pop(middle() + Vector2(facing * 8 + t % 12, -14), "@note")
			if t == 40:
				RunPickup.lay(get_parent(), gift, middle() + Vector2(0, -10), Vector2(-0.8, -3.6))
			if t >= PLAY_STEPS:
				st = "leave"
				t = 0
		"leave":
			if not ActWorld.view().grow(30).has_point(Vector2i(position)) or t > 600 or wall != 0:
				queue_free()
	queue_redraw()


func _draw() -> void:
	match st:
		"tied": RunArt.person(self, kind, "tied", "loop", fmod(t / 90.0, 1.0), Vector2.ZERO, true)
		"play": RunArt.person(self, kind, "stand~play", "loop", fmod(t / 32.0, 1.0), Vector2.ZERO, facing < 0)
		"leave": RunArt.person(self, kind, "walk~play", "loop", fmod(t / 36.0, 1.0), Vector2.ZERO, facing < 0)
