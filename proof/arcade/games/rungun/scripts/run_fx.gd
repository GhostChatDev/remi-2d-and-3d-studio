class_name RunFx
extends Node2D
## Everything that bangs, burns, splashes, falls to pieces or is said out loud. One node in the world; call it from anywhere.
## Pieces fall, turn, hop on the floor and stay a moment; there is a limit for each kind, the oldest goes first.

const PIECES_MAX: int = 90
const BOOMS_MAX: int = 40
const PULL: float = 0.22                       # px per step² down
const RATE: Dictionary = {"boom_s": 3, "boom_m": 3, "boom_l": 4, "puff": 4, "dust": 3, "spark": 2, "splash": 3, "flash_w": 2, "laser_end": 2}   # steps a frame
const SIZES: Array[String] = ["boom_s", "boom_m", "boom_l"]

static var current: RunFx = null

var booms: Array[Dictionary] = []              # {art, at, t, flip}
var pieces: Array[Dictionary] = []             # {art, frame, at, v, turn, spin, left, hop}
var later: Array[Dictionary] = []              # explosions to come: {in, at, size, sound}
var talk: Array[Dictionary] = []               # {of, text, left, up}
var pops: Array[Dictionary] = []               # numbers and words that rise: {at, text, left, colour}
var dice := RandomNumberGenerator.new()        # only for the picture


func _init() -> void:
	z_index = 30
	process_physics_priority = 40


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


static func show_at(art: String, at: Vector2, flip: bool = false) -> void:
	if current != null:
		if current.booms.size() >= BOOMS_MAX:
			current.booms.pop_front()
		current.booms.append({"art": art, "at": at, "t": 0, "flip": flip})


static func puff(at: Vector2) -> void:
	show_at("puff", at)


static func dust(at: Vector2, flip: bool = false) -> void:
	show_at("dust", at, flip)


static func spark(at: Vector2, dull: bool) -> void:
	show_at("spark", at)
	SndBox.play("run_clank" if dull else "run_tick", at, 0.15)


static func splash(at: Vector2) -> void:
	show_at("splash", at)
	SndBox.play("run_splash", at)


## The picture and the noise of an explosion. size 0, 1 or 2.
static func boom(at: Vector2, size: int = 1) -> void:
	show_at(SIZES[size], at)
	SndBox.play(["run_pop", "blast", "run_big_blast"][size], at)
	ActJuice.shake([0.12, 0.4, 0.8][size])
	if size == 2:
		ActJuice.flash(0.35, Color("#fff0c0"))


## An explosion that hurts everyone of the other teams and weak walls within r px.
static func blast(team: int, at: Vector2, r: float, damage: int, from: Variant = null) -> void:
	boom(at, 2 if r > 44.0 else (1 if r > 18.0 else 0))
	var box := Rect2i(Vector2i(at) - Vector2i(int(r), int(r)), Vector2i(int(r), int(r)) * 2)
	if team == ActBox.HERO:
		ActWorld.strike_walls(box, damage)
	for b: ActBox in ActBox.all.duplicate():
		if is_instance_valid(b) and b.team != team and b.on and b.safe <= 0 and b.rect().intersects(box):
			var dx := b.rect().get_center().x - at.x
			b.taker.call({"name": "blast", "damage": damage, "knock": (2.2 if dx >= 0.0 else -2.2), "launch": 4.6, "stun": 10, "freeze": 0, "from": from if is_instance_valid(from) else null,
				"dir": 1 if dx >= 0.0 else -1, "kind": "blast", "pierces_guard": true, "at": at})


## `count` small explosions all over a rectangle, one after the other, and a big one at the end.
static func chain(r: Rect2, count: int, every: int = 6, last: int = 2) -> void:
	if current == null:
		return
	for i in count:
		current.later.append({"in": i * every, "at": r.position + r.size * Vector2(current.dice.randf(), current.dice.randf()), "size": 0 if i % 3 else 1})
	if last >= 0:
		current.later.append({"in": count * every, "at": r.get_center(), "size": last})


## Something breaks into many pieces. kinds: names of pictures, mixed.
static func scrap(at: Vector2, kinds: Array, count: int, speed: float = 3.0, dir: float = 0.0, wide: float = 8.0) -> void:
	if current == null:
		return
	for i in ceili(count * (0.5 if ActJuice.calm else 1.0)):
		var d := current.dice
		var way := Vector2.from_angle(-PI * d.randf_range(0.08, 0.92)) * speed * d.randf_range(0.4, 1.2) + Vector2(dir, 0)
		current._piece(kinds[i % kinds.size()], at + Vector2(d.randf_range(-wide, wide), d.randf_range(-wide, wide) * 0.6), way, d.randi_range(60, 130))


static func shell(at: Vector2, side: int, big: bool) -> void:
	if current != null:
		current._piece("shell", at, Vector2(-side * current.dice.randf_range(0.6, 1.6), -current.dice.randf_range(1.8, 3.0)) * (1.2 if big else 1.0), 80)


## Throws one picture away that keeps its shape: a helmet, a shield, a lid.
static func toss(art: String, frame: int, at: Vector2, v: Vector2) -> void:
	if current != null:
		current._piece(art, at, v, 120, frame)


func _piece(art: String, at: Vector2, v: Vector2, left: int, frame: int = -1) -> void:
	if pieces.size() >= PIECES_MAX:
		pieces.pop_front()
	pieces.append({"art": art, "frame": frame if frame >= 0 else dice.randi_range(0, RunArt.count(art) - 1), "at": at, "v": v, "turn": dice.randf() * TAU, "spin": dice.randf_range(-0.3, 0.3), "left": left, "hop": 0})


## A little bubble over someone's head. up: px over the feet.
static func say(of: Node2D, text: String, steps: int = 60, up: float = 46.0) -> void:
	if current == null:
		return
	current.talk = current.talk.filter(func(b: Dictionary) -> bool: return is_instance_valid(b.of) and b.of != of)
	current.talk.append({"of": of, "text": text, "left": steps, "up": up})


static func pop(at: Vector2, text: String, colour: Color = Color("#ffe06a")) -> void:
	if current != null:
		current.pops.append({"at": at, "text": text, "left": 44, "colour": colour})


func _physics_process(_delta: float) -> void:
	if not ActStep.running():
		return
	for l in later:
		l.in -= 1
		if l.in < 0:
			boom(l.at, l.size)
	later = later.filter(func(l: Dictionary) -> bool: return l.in >= 0)
	for b in booms:
		b.t += 1
	booms = booms.filter(func(b: Dictionary) -> bool: return b.t < RunArt.count(b.art) * RATE.get(b.art, 3))
	for p in pieces:
		_fall(p)
	pieces = pieces.filter(func(p: Dictionary) -> bool: return p.left > 0)
	for b in talk:
		b.left -= 1
	talk = talk.filter(func(b: Dictionary) -> bool: return b.left > 0 and is_instance_valid(b.of))
	for t in pops:
		t.left -= 1
		t.at.y -= 0.7 if t.left > 20 else 0.1
	pops = pops.filter(func(t: Dictionary) -> bool: return t.left > 0)
	queue_redraw()


func _fall(p: Dictionary) -> void:
	p.left -= 1
	if p.hop >= 3:
		return
	p.v.y += PULL
	p.at += p.v
	p.turn += p.spin
	if p.v.y > 0.0 and (ActWorld.solid(Rect2i(int(p.at.x), int(p.at.y), 1, 2)) or ActWorld.one_way(int(p.at.y), int(p.at.x), int(p.at.x) + 1)):
		p.hop += 1
		if p.art == "shell" and p.hop == 1:
			SndBox.play("run_shell", p.at, 0.2)
		p.v = Vector2(p.v.x * 0.6, -p.v.y * 0.45)
		p.at.y -= 1.0
		p.spin *= 0.5
		if p.hop >= 3:
			p.turn = PI / 2.0 if p.art == "shield" else roundf(p.turn / PI) * PI


func _draw() -> void:
	for p in pieces:
		if p.left > 24 or p.left % 4 < 2:
			var step := roundf(p.turn / (PI / 8.0)) * PI / 8.0
			RunArt.draw(self, p.art, p.frame, p.at, false, step if p.art != "shell" else 0.0)
	for b in booms:
		RunArt.draw(self, b.art, b.t / int(RATE.get(b.art, 3)), b.at, b.flip)
	for t in pops:
		if t.text == "@note":
			RunArt.draw(self, "note", t.left / 6 % 4, t.at + Vector2(sin(t.left * 0.2) * 3, 0))
			continue
		SprFont.draw(self, t.text, t.at.round(), t.colour if t.left > 10 or t.left % 2 else Color.TRANSPARENT, {"align": 0.5, "outline": Color("#15121c")})
	var used: Array[Rect2] = []
	for b in talk:
		_bubble(b, used)


## `used`: places of the other bubbles; the later one goes above them.
func _bubble(b: Dictionary, used: Array[Rect2]) -> void:
	var at: Vector2 = ((b.of as Node2D).global_position - Vector2(0, b.up)).round()
	var wide := SprFont.measure(b.text, 1.0, true).x + 7.0
	var view := ActWorld.view()
	var x := clampf(at.x - wide * 0.5, view.position.x + 2, view.end.x - wide - 2)
	at.y = maxf(at.y, view.position.y + 14)
	var r := Rect2(roundf(x), at.y - 11, wide, 11)
	while used.any(func(o: Rect2) -> bool: return o.intersects(r)):
		r.position.y -= 14
	used.append(r.grow(1))
	draw_rect(r.grow(1), Color("#15121c"))
	draw_rect(r, Color("#fff8ec"))
	draw_colored_polygon([Vector2(at.x - 3, at.y), Vector2(at.x + 3, at.y), Vector2(at.x, at.y + 4)], Color("#fff8ec"))
	SprFont.draw(self, b.text, r.position + Vector2(4, 3), Color("#15121c"), {"small": true})
