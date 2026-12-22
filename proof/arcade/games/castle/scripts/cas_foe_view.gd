class_name CasFoeView
extends RefCounted
## Finds the frame of a baked sheet for what a foe does. White for a moment when it is hit, coloured by what it suffers.

const CASTS: Array[String] = ["aimed", "fan", "ring", "spiral", "lob", "rain", "wave", "beam", "summon"]
static var _white: Array[ShaderMaterial] = [null, null]
static var _edge: ShaderMaterial = null

var art: SprSheet
var tint: Color = Color.WHITE         # frozen, burning ... set by CasPains


func _init(kind: String) -> void:
	art = SprSheet.open("res://games/castle/art/" + kind)


## A Callable does not keep its object alive, so the foe keeps its view.
static func dress(f: ActFoe, kind: String) -> void:
	var view := CasFoeView.new(kind)
	f.set_meta("view", view)
	f.painter = view.draw


## The flash of a hit. A lord fills half the picture: he only grows lighter, and so does everybody with "less motion".
static func white(soft: bool) -> ShaderMaterial:
	var i := int(soft)
	if _white[i] == null:
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = "shader_type canvas_item;\nvoid fragment() { vec4 c = texture(TEXTURE, UV); COLOR = vec4(mix(c.rgb, vec3(1.0, 0.97, 0.9), %s), c.a * COLOR.a); }" % ("0.38" if soft else "1.0")
		_white[i] = m
	return _white[i]


## A thin pale edge all round, so a dark foe never melts into a dark wall.
static func edge() -> ShaderMaterial:
	if _edge == null:
		_edge = ShaderMaterial.new()
		_edge.shader = Shader.new()
		_edge.shader.code = "shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 d = TEXTURE_PIXEL_SIZE;
	float near = min(min(texture(TEXTURE, UV + vec2(d.x, 0.0)).a, texture(TEXTURE, UV - vec2(d.x, 0.0)).a), min(texture(TEXTURE, UV + vec2(0.0, d.y)).a, texture(TEXTURE, UV - vec2(0.0, d.y)).a));
	COLOR.rgb = mix(COLOR.rgb, vec3(0.80, 0.86, 1.0), (1.0 - step(0.5, near)) * step(0.5, c.a) * 0.6);
}"
	return _edge


func draw(body: ActBody, s: Dictionary) -> void:
	var f := body as ActFoe
	body.material = white(f is ActBoss or ActJuice.calm) if s.flash else edge()
	var clip := "walk"
	var phase := "loop"
	var t: float = fmod(f.steps / 44.0, 1.0)
	var p: String = f.pattern.get("type", "")
	var act := "attack"
	if art.has("cast"):
		act = "rush" if p == "charge" else "leap" if p in ["leap", "swoop"] else "cast" if p in CASTS else "attack"
	match f.st:
		"sleep", "move":
			if absf(f.vel.x) < 0.1 and not f.flies() and art.has("idle"):
				clip = "idle"
		"warn":
			clip = act if art.has("cast") and act != "attack" else "warn"
			phase = "startup"
			t = s.t
		"attack":
			clip = act
			phase = "active"
			t = clampf(f.t / 12.0, 0.0, 0.99) if p not in ["charge", "swoop", "leap"] else fmod(f.t / 14.0, 1.0)
		"recover":
			clip = act
			phase = "recovery"
			t = s.t
		"stun", "fly", "down", "dizzy":
			clip = "hit"
			phase = "stun"
			t = 0.5
		"change":
			clip = "pose"
			phase = "active"
			t = fmod(f.t / 20.0, 1.0)
		"dead":
			clip = "ko"
			phase = "stun"
			t = s.t
	var c := tint
	if f.st == "dead":
		c.a = clampf(2.0 * (1.0 - float(f.t) / int(f.data.dead_steps)), 0.0, 1.0)
	if f.st == "dizzy" and not s.flash:
		c = c.lerp(Color("#ffe27a"), 0.25)
	var up := Vector2(0, -3.0 + sin(f.steps * 0.09) * 2.0) if f.flies() and f.st != "dead" else Vector2.ZERO
	if f.st == "dead" and f.t > 4 and not art.has("cast"):
		_crumble(f, c)
	art.draw(body, clip, phase, t, up, f.facing < 0, c)
	if f.st == "dizzy":
		for i in 3:
			var a := f.steps * 0.12 + TAU * i / 3.0
			body.draw_rect(Rect2(Vector2(cos(a) * 12.0, -f.size.y - 6 + sin(a) * 3.0).round(), Vector2(2, 2)), Color("#ffe27a"))


## Little flames that go up from what is left.
func _crumble(f: ActFoe, c: Color) -> void:
	for i in 7:
		var k := fmod(f.t / 24.0 + i * 0.37, 1.0)
		var at := Vector2(sin(i * 2.4) * f.size.x * 0.6, -k * 34.0 - i * 2.0).round()
		f.draw_rect(Rect2(at, Vector2(2, 3)), Color(Color("#ffb040") if i % 2 else Color("#fff0a0"), c.a * (1.0 - k)))


## Shots of the house: what flies looks like what it is.
static func shot(on: ActShots, s: Dictionary) -> void:
	var at: Vector2 = s.at.round()
	var spin: float = s.age * 0.35
	var c: Color = s.colour
	match s.clip:
		"bolt":
			var way: Vector2 = s.v.normalized()
			on.draw_line(at - way * 9, at + way * 4, Color("#2a1420"), 3.0)
			on.draw_line(at - way * 8, at + way * 3, Color("#ffd8a0"), 1.0)
			on.draw_rect(Rect2(at + way * 3 - Vector2.ONE, Vector2(3, 3)), Color("#ff6b7d"))
		"dish", "halo":
			var wide := absf(cos(spin)) * 0.75 + 0.25
			var r: float = s.size * 0.75
			var edge := Color("#ffd860") if s.clip == "halo" else Color("#ff6b7d")
			on.draw_set_transform(at, 0.0, Vector2(1.0, wide))
			on.draw_circle(Vector2.ZERO, r + 1.5, Color("#2a1020"))
			on.draw_circle(Vector2.ZERO, r + 0.5, edge)
			on.draw_circle(Vector2.ZERO, r - 1.5, Color("#fff8e0"))
			on.draw_set_transform(Vector2.ZERO)
		"cleaver", "taper", "tome", "page":
			on.draw_set_transform(at, spin if s.clip != "taper" else s.v.angle(), Vector2.ONE)
			if s.clip == "cleaver":
				on.draw_rect(Rect2(-6, -5, 10, 10), Color("#2a1020"))
				on.draw_rect(Rect2(-5, -4, 8, 8), Color("#dfe8f4"))
				on.draw_rect(Rect2(3, -1, 7, 3), Color("#ff6b5a"))
			elif s.clip == "taper":
				on.draw_rect(Rect2(-7, -2, 14, 4), Color("#2a1020") if s.team == ActBox.HERO else Color("#d82a4a"))
				on.draw_rect(Rect2(-6, -1, 11, 2), Color("#fff4d0"))
				on.draw_rect(Rect2(4, -2, 4, 3), Color("#ffb040"))
			elif s.clip == "tome":
				on.draw_rect(Rect2(-6, -5, 12, 10), Color("#2a1020"))
				on.draw_rect(Rect2(-5, -4, 10, 8), Color("#d84a6a"))
				on.draw_rect(Rect2(-5, 2, 10, 2), Color("#f4e8c8"))
			else:
				on.draw_rect(Rect2(-5, -4, 9, 8), Color("#4a1430"))
				on.draw_rect(Rect2(-4, -3, 7, 6), Color("#fff4dc"))
				on.draw_rect(Rect2(-3, -1, 5, 1), Color("#e84a6a"))
			on.draw_set_transform(Vector2.ZERO)
		"wax":
			on.draw_circle(at, s.size * 0.5 + 1.5, Color("#5a2a1c"))
			on.draw_circle(at, s.size * 0.5 + 0.5, Color("#ffd890"))
			on.draw_rect(Rect2(at - Vector2(1, 2), Vector2(2, 2)), Color.WHITE)
		"wave", "thorn":
			var mine: bool = s.team == ActBox.HERO
			for i in 3:
				var h := (7.0 + 5.0 * sin(s.age * 0.6 + i * 1.7)) + (4.0 if i == 1 else 0.0)
				var x := at.x - 7 + i * 5
				var low: float = at.y + s.size * 0.5
				on.draw_primitive([Vector2(x - 1, low), Vector2(x + 2, low - h - 2), Vector2(x + 5, low)], [Color("#4a1420"), Color("#4a1420"), Color("#4a1420")], [])
				on.draw_primitive([Vector2(x, low), Vector2(x + 2, low - h), Vector2(x + 4, low)], [c, Color.WHITE if mine else Color("#ffd0a0"), c], [])
		"fire", "ember":
			var r: float = s.size * 0.5
			for i in (4 if s.clip == "fire" else 1):
				var x := (at.x + (i - 1.5) * r * 0.55) if s.clip == "fire" else at.x
				var h := 6.0 + 4.0 * sin(s.age * 0.5 + i * 2.1)
				var low := at.y + (r if s.clip == "fire" else 3.0)
				on.draw_primitive([Vector2(x - 4, low), Vector2(x, low - h - 5), Vector2(x + 4, low)], [Color("#d8402a"), Color("#ff8a3a"), Color("#d8402a")], [])
				on.draw_primitive([Vector2(x - 2, low), Vector2(x, low - h), Vector2(x + 2, low)], [Color("#fff0a0"), Color("#ffd860"), Color("#fff0a0")], [])
		"glass":                                 # the Host drinks to you
			on.draw_set_transform(at, sin(spin) * 0.7, Vector2.ONE)
			on.draw_colored_polygon([Vector2(-6, -8), Vector2(6, -8), Vector2(5, -1), Vector2(2, 2), Vector2(2, 5), Vector2(5, 8), Vector2(-5, 8), Vector2(-2, 5), Vector2(-2, 2), Vector2(-5, -1)], Color("#2a1020"))
			on.draw_rect(Rect2(-4, -7, 8, 6), Color("#ff4a6a"))
			on.draw_rect(Rect2(-4, -7, 8, 2), Color("#fff4dc"))
			on.draw_rect(Rect2(-3, -1, 6, 1), Color("#ff4a6a"))
			on.draw_rect(Rect2(-1, 1, 2, 5), Color("#fff4dc"))
			on.draw_rect(Rect2(-3, 6, 6, 1), Color("#fff4dc"))
			on.draw_set_transform(Vector2.ZERO)
		"moth":
			var flap := absf(sin(spin * 1.6)) * 4.0 + 1.0
			on.draw_rect(Rect2(at.x - 4, at.y - flap, 3, flap + 1), c)
			on.draw_rect(Rect2(at.x + 2, at.y - flap, 3, flap + 1), c)
			on.draw_rect(Rect2(at - Vector2(1, 1), Vector2(2, 4)), Color("#fff8ff"))
		"oil":
			on.draw_circle(at, 4.5, Color("#2a1020"))
			on.draw_circle(at, 3.5, Color("#e08a3a"))
			on.draw_rect(Rect2(at.x - 1, at.y - 7, 3, 4), Color("#ffe88a") if s.age / 3 % 2 else Color("#ff8a3a"))
		"note":
			on.draw_arc(at, s.size * 0.5, 0, TAU, 20, Color(c, 0.8), 2.0)
			on.draw_arc(at, s.size * 0.5 - 3.0, 0, TAU, 20, Color(1, 1, 1, 0.5), 1.0)
		_:
			on.draw_circle(at, s.size * 0.5 + 1.5, Color("#2a0f1c"))
			on.draw_circle(at, s.size * 0.5 + 0.5, c)
			on.draw_circle(at, maxf(s.size * 0.5 - 1.0, 1.0), Color.WHITE)
