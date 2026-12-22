class_name ArnLesson
extends Control
## The first lessons: ten short steps with Tove, one new thing each. The other one does exactly what the step needs, slowly at first,
## and a step is done only when the rules themselves say so: a guard, a dodge, a broken throw.

signal finished

## id, name, words, the keys to press, how often, and what the other one does: move, distance in mm, speed of the world while he does it
const STEPS: Array[Dictionary] = [
	{"id": "walk", "name": "Walk", "words": "Walk up to the other one, then back away again.", "cmd": "6", "times": 1},
	{"id": "guard", "name": "Guard", "words": "He will punch. Stand still, or hold back: both guard.", "cmd": "4", "times": 2, "move": "jab", "gap": 850, "slow": 0.6, "miss": "Do not walk into it and do not crouch. Just hold back."},
	{"id": "low", "name": "Guard low", "words": "Now he kicks at your feet. Crouch, and hold down and back.", "cmd": "1", "times": 2, "move": "shin", "gap": 950, "slow": 0.6, "miss": "Low blows go under a standing guard. Get down before it lands."},
	{"id": "side", "name": "Step aside", "words": "His stamp goes straight ahead. Tap up or down as he lifts his foot, and it misses.", "cmd": "8", "times": 2, "move": "stone_step", "gap": 900, "slow": 0.6, "miss": "Tap it, do not hold it: held up is a jump."},
	{"id": "punish", "name": "Punish", "words": "Now guard the same stamp. He is slow after it: hit back at once.", "cmd": "LP", "times": 2, "move": "stone_step", "gap": 800, "slow": 0.7, "miss": "Wait until the blow is on your guard, then hit without waiting."},
	{"id": "throw", "name": "Throw", "words": "No guard stops a throw. Go near and press both left buttons.", "cmd": "LP+LK", "times": 1, "miss": "Nearer. An arm is long, a throw is short."},
	{"id": "break", "name": "Break a throw", "words": "Now he grabs you with the left. Press your left hand alone as he takes hold.", "cmd": "LP", "times": 1, "move": "grapple_l", "gap": 680, "slow": 0.45, "miss": "Only the left hand, the moment his hands are on you."},
	{"id": "launch", "name": "Launch", "words": "Some blows throw him up. Go near, press down and forward with the right hand.", "cmd": "3+RP", "times": 1, "miss": "Nearer, and hold down and forward before you press."},
	{"id": "juggle", "name": "Juggle", "words": "Launch him, and as soon as your fist is back: left hand, right hand.", "cmd": "3+RP+5+LP+5+RP", "times": 1, "miss": "Three blows before the floor has him. Sooner with the left hand!"},
	{"id": "lantern", "name": "The lantern", "words": "Light the lantern on your fists. Then press the same again to snuff it out on him.", "cmd": "RP+LK", "times": 1, "miss": "The light lasts ten seconds. Go near and press the same two again."},
]
const HERO: String = "tove"
const OTHER: String = "idris"
const CALM: int = 40                  ## steps both must be free before he comes again
const CUE: int = 24                   ## steps he shows that he is coming
const CHEER: int = 70

var fight: ArnFight
var at: int = 0
var done: int = 0                     ## times this step was done
var cheer: int = 0                    ## counts down after a step
var note: String = ""                 ## what to do better
var tries: int = 0

var _start: PackedInt64Array
var _t: int = 0
var _free: int = 0
var _cue: int = 0
var _near: bool = false
var _stepped_at: int = -999
var _this_time: bool = false          ## this blow of his has already counted


func _init() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR


func begin(f: ArnFight, first: int = 0) -> void:
	fight = f
	_start = f.sim.save()
	f.said.connect(_hear)
	go_to(first)


func step() -> Dictionary:
	return STEPS[at]


func go_to(which: int) -> void:
	at = clampi(which, 0, STEPS.size() - 1)
	done = 0
	tries = 0
	cheer = 0
	note = ""
	_place_back()


func _place_back() -> void:
	fight.jump_to(_start)
	fight.said.emit({"id": "new_round", "who": 0})   # the words of the last try go
	@warning_ignore("integer_division")
	var half: int = step().get("gap", 1400) / 2
	fight.sim.fighters[0].x = -half
	fight.sim.fighters[1].x = half
	fight.camera.reset(fight.sim)
	fight.wide = 0.9
	fight.camera.v_offset = 0.24                       # the words stand above the heads
	_free = 0
	_cue = 0
	_near = false
	_this_time = false


## The buttons of both for this step of the screen.
func think(mine: int) -> PackedInt32Array:
	var sim: FightSim = fight.sim
	var me: FightBody = sim.fighters[0]
	var it: FightBody = sim.fighters[1]
	for b in sim.fighters:                             # nobody runs out of anything here
		b.hp = maxi(b.hp, 130)
		if b.is_free() and b.taken == 0:
			b.hp = b.data.hp
			if b.glow == 0 and step().id == "lantern":
				b.glow_used = 0
	_free = _free + 1 if me.is_free() and it.is_free() else 0
	var his: int = 0
	if cheer == 0 and step().has("move") and fight.will_step():
		his = _come(sim, it)
	sim.rules.neutral_guard = it.state == FightBody.State.ATTACK   # you guard by standing still; he does not, or nothing would ever hit him
	if _free > 20 and not me.looks_right:              # the arrows on the screen are for the left side
		_place_back()
	return [mine, his]


## Walks to his distance, shows that he comes, strikes.
func _come(sim: FightSim, it: FightBody) -> int:
	if _free < CALM:
		_cue = 0
		return 0
	if sim.gap > step().gap + 60 and _cue == 0:
		return FightInput.bits_for(6, 0, it.looks_right)
	_cue += 1
	if _cue >= CUE:
		_cue = 0
		_free = 0
		_this_time = false
		FightAct.start(sim, it, it.data.get_move(step().move).index, true)
		fight.slow(minf(1.0, step().slow + 0.1 * done + (0.0 if done == 0 else 0.15)), 90)
	return 0


## After the rules have made their step.
func watch() -> void:
	_t += 1
	queue_redraw()
	if cheer > 0:
		cheer -= 1
		if cheer == 0:
			if at == STEPS.size() - 1:
				finished.emit()
			else:
				go_to(at + 1)
		return
	var sim: FightSim = fight.sim
	var me: FightBody = sim.fighters[0]
	var it: FightBody = sim.fighters[1]
	if me.state == FightBody.State.SIDE:
		_stepped_at = sim.step_no
	match step().id:
		"walk":
			_near = _near or sim.gap < 1000
			if _near and sim.gap > 1500:
				_good()
		"launch":
			if it.state == FightBody.State.LAUNCHED and it.y > 200:
				_good()
		"break":
			if me.state == FightBody.State.DOWN and me.t == 1:
				_missed()
		"juggle":
			if it.state == FightBody.State.LAUNCHED and it.taken >= 3:
				_good()


func _hear(e: Dictionary) -> void:
	if cheer > 0:
		return
	var id: String = step().id
	match e.id:
		"block":
			if e.who == 1 and id in ["guard", "low"]:
				_good()
		"whiff":
			if e.who == 1 and id == "side" and fight.sim.step_no - _stepped_at < 45:
				_good()
		"hit", "counter":
			if e.who == 1 and id != "break":
				_missed()
			elif e.who == 0 and id == "punish" and e.get("punish", false):
				_good()
			elif e.who == 0 and id == "lantern" and e.move == "snuff":
				_good()
			elif e.who == 0 and id in ["juggle", "launch"]:
				tries += 1
				note = step().miss if tries > 4 else note
				if tries > 2 and id == "juggle":         # slower for whoever does not find it
					fight.slow(0.6, 90)
		"throw":
			if e.who == 0 and id == "throw":
				_good()
		"tech":
			if e.who == 0 and id == "break":
				_good()


func _good() -> void:
	if _this_time and step().has("move"):
		return
	_this_time = true
	done += 1
	note = ""
	SndBox.play("select")
	if done >= step().times:
		cheer = CHEER
		SndBox.play("level_up" if SndBox.has("level_up") else "heal")


func _missed() -> void:
	tries += 1
	note = step().get("miss", "")


# ---------------------------------------------------------------- the picture

func _draw() -> void:
	if fight == null or not is_instance_valid(fight):
		return
	var s: Dictionary = step()
	var r := Rect2(size.x * 0.5 - 375, 86, 750, 100)
	ArnStyle.plate(self, r, 0, Color(ArnStyle.INK, 0.86), Color(ArnStyle.INK, 0.70))
	draw_rect(Rect2(r.position, Vector2(4, r.size.y)), ArnStyle.GOOD if cheer > 0 else ArnStyle.LAMP)
	var x: float = r.position.x + 24
	ArnStyle.text(self, Vector2(x, r.position.y + 34), "%d   %s" % [at + 1, s.name], 27, ArnStyle.LAMP, -1, true)
	ArnStyle.block(self, Vector2(x, r.position.y + 62), "Well done." if cheer > 0 else s.words, 19, ArnStyle.PAPER, 510)
	for i in STEPS.size():
		draw_circle(Vector2(r.end.x - 22 - (STEPS.size() - 1 - i) * 20, r.position.y + 20), 6.0, ArnStyle.GOOD if i < at or i == at and cheer > 0 else (ArnStyle.LAMP if i == at else Color("#3a3542")))
	ArnStyle.command(self, Vector2(r.end.x - 200, r.position.y + 54), s.cmd, 26)
	ArnStyle.text(self, Vector2(r.end.x - 200, r.position.y + 88), keys_of(s.cmd), 17 if keys_of(s.cmd).length() < 22 else 14, ArnStyle.SOFT)
	if s.times > 1:
		for i in s.times:
			ArnStyle.lantern(self, Vector2(r.end.x - 26 - i * 26, r.position.y + 80), 9.0, ArnStyle.LAMP if i < done else Color("#3a3542"), 1.0 if i < done else 0.0)
	if note != "" and cheer == 0:
		ArnStyle.text(self, Vector2(size.x * 0.5, size.y - 66), note, 20, ArnStyle.HOT.lightened(0.35), 0, true, 7)
	if _cue > 0:
		ArnStyle.text(self, Vector2(size.x * 0.5, size.y - 102), "He comes!", 30, Color(ArnStyle.LAMP, 0.5 + 0.5 * absf(sin(_t * 0.3))), 0, true, 9)
	ArnStyle.text(self, Vector2(size.x * 0.5, size.y - 14), way_out(), 16, ArnStyle.SOFT, 0, false, 5)


static func way_out() -> String:
	return "The pause button, top right: leave out a step, or stop" if ArnPad.thumbs() else "Esc: leave out a step, or stop"


## "U + J" for a command, as the keys are set now.
static func keys_of(cmd: String) -> String:
	var out: PackedStringArray = []
	for part in cmd.split("+5+"):                      # one after the other
		var now: PackedStringArray = []
		for word in part.split("+"):
			if FightInput.NAMES.has(word):
				now.append(ArnPad.word_for(["lp", "rp", "lk", "rk", "lamp", "super"][FightInput.NAMES.keys().find(word)]))
				continue
			if ArnPad.thumbs() and (cmd.contains("P") or cmd.contains("K")):
				continue                               # the arrow above says it, the words on the glass are long
			var d: int = word.to_int()
			for way: Array in [["up", d >= 7], ["down", d <= 3], ["left", d % 3 == 1], ["right", d % 3 == 0]]:
				if way[1]:
					now.append(ArnPad.word_for(way[0]))
		if not now.is_empty():
			out.append(" + ".join(now))
	return ",  ".join(out)
