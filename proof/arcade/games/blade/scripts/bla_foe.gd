class_name BlaFoe
extends ActFoe
## The small foes: husks with a lamp for a head, marksmen, gatekeepers, rams, moths and springers. ActFoe with own numbers and pictures.
##   var foe := BlaFoe.create("husk"); world.add_child(foe); foe.place(at)
## `points` is what beating one is worth for the style, `sheet` the picture; the clip names are those of the contract.

const ALL: Dictionary = {
	"husk": {"base": "walker", "hp": 9, "size": Vector2i(14, 28), "speed": 0.7, "sight": 48, "rest": 34, "damage": 2, "sheet": "husk", "colour": Color("#ffd060"), "points": 100,
		"pattern": {"type": "strike", "clip": "sword_1", "warn": 24, "active": 6, "lunge": 2.2, "recover": 34, "box": Rect2i(0, -26, 34, 22), "arc": 32.0}},
	"marksman": {"base": "shooter", "hp": 6, "size": Vector2i(14, 30), "sight": 170, "sight_y": 60, "rest": 64, "damage": 2, "sheet": "marksman", "colour": Color("#6cf0d0"), "points": 120,
		"pattern": {"type": "aimed", "clip": "shoot", "warn": 30, "shots": 2, "every": 16, "recover": 30, "shot": {"speed": 2.4, "size": 6}}},
	"gatekeeper": {"base": "shield", "hp": 14, "size": Vector2i(18, 32), "speed": 0.5, "sight": 44, "rest": 40, "turn": 24, "damage": 3, "sheet": "gatekeeper", "colour": Color("#8a96b0"), "points": 200,
		"pattern": {"type": "strike", "clip": "shoulder", "warn": 28, "active": 9, "lunge": 2.6, "recover": 46, "box": Rect2i(0, -30, 26, 28)}},
	"ram": {"base": "charger", "hp": 22, "size": Vector2i(24, 34), "speed": 0.6, "sight": 150, "sight_y": 34, "rest": 46, "poise": 9, "weight": 0.8, "damage": 4, "sheet": "ram", "colour": Color("#d08040"), "points": 300,
		"pattern": {"type": "charge", "clip": "run", "warn": 36, "speed": 3.6, "steps": 80, "recover": 30, "dizzy": 80, "damage": 4}},
	"moth": {"base": "flyer", "hp": 4, "size": Vector2i(18, 14), "speed": 0.8, "sight": 120, "sight_y": 120, "rest": 54, "damage": 2, "sheet": "moth", "colour": Color("#d86ad8"), "points": 80,
		"pattern": {"type": "swoop", "clip": "swoop", "warn": 26, "speed": 3.2, "steps": 38, "recover": 30}},
	"springer": {"base": "jumper", "hp": 5, "size": Vector2i(18, 14), "sight": 110, "sight_y": 80, "rest": 44, "damage": 2, "sheet": "springer", "colour": Color("#8ae05a"), "points": 80,
		"pattern": {"type": "leap", "clip": "leap", "warn": 22, "steps": 34, "recover": 26}},
	"copy": {"base": "shooter", "hp": 1, "size": Vector2i(16, 40), "flies": true, "sight": 400, "sight_y": 400, "rest": 20, "damage": 2, "touch": false, "sheet": "mirelle", "ghost": true, "colour": Color("#b8f0ff"), "points": 0,
		"pattern": {"type": "aimed", "clip": "palm", "warn": 34, "shots": 1, "recover": 60, "shot": {"speed": 2.4, "size": 6, "clip": "shard"}}},
	"dummy": {"base": "walker", "brain": "stand", "hp": 9999, "size": Vector2i(14, 28), "touch": false, "sight": 0, "sheet": "husk", "colour": Color("#ffd060"), "juggle": 14, "points": 0},
}
const CUT: Array[String] = ["husk", "marksman", "gatekeeper", "ram", "copy"]      # these fall in two halves, the others burst

var fx: BlaFx = null
var last_hit: String = ""           # name of the blow that came in last


static func create(which: String, over: Dictionary = {}) -> BlaFoe:
	var f := BlaFoe.new()
	var own: Dictionary = ALL[which]
	f.setup(which, (KINDS[own.base] as Dictionary).merged(own, true).merged(over, true))
	return f


func sheet() -> SprSheet:
	var name_: String = data.sheet
	return BlaPaint.sheet(name_) if name_ in ["moth", "springer"] else SprSheet.open("res://games/blade/art/" + name_)


func frame() -> Array:
	var s := state()
	var clip: String = s.clip
	var phase: String = s.phase
	if data.sheet in ["moth", "springer"]:
		phase = "loop"
		clip = "ready" if st == "warn" else ("go" if st in ["attack", "fly"] or not (on_floor or flies()) else "idle")
	elif clip == "idle" and kind == "marksman":
		clip = "aim_f"
	elif clip == "hook":
		clip = "sword_1"
	elif clip == "ko":
		clip = "launched"
	return [clip, phase, s.t, facing < 0]


func show_picture() -> void:
	if fx != null:
		if st == "attack" and t == 0 and pattern.has("arc"):
			fx.arc(middle(), facing, pattern.arc, -120.0, 60.0, 11.0, Color("#ff5a6c"))
		if st == "attack" and pattern.type in ["charge", "swoop", "leap"] and steps % 4 == 0:
			fx.ghost_of(sheet(), position, frame(), Color("#ff5a6c"))
	super()


func take(hit: Dictionary) -> String:
	last_hit = hit.get("name", "")
	return super(hit)


func _die(dir: int) -> void:
	super(dir)
	if fx == null:
		return
	if data.sheet in ["moth", "springer"]:
		ActJuice.burst(middle(), 14, Color.WHITE)
		fx.ring(middle(), 26.0, data.colour, 12)
	else:
		fx.split(sheet(), frame(), position, dir, data.colour)
	visible = false


func draw_shape() -> void:
	if st == "dead":
		return
	var f := frame()
	var art := sheet()
	if _flash > 2:
		art = fx.white(art)
	elif st == "warn" and t / 3 % 2 == 0:
		fx.white(art).draw(self, f[0], f[1], f[2], Vector2(facing, 0), f[3], Color("#ff5a6c"))
		fx.white(art).draw(self, f[0], f[1], f[2], Vector2(-facing, -1), f[3], Color("#ff5a6c"))
	elif st != "sleep":                # a thin rim of its own colour: dark foes stay readable before dark places
		for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, -1)]:
			fx.white(sheet()).draw(self, f[0], f[1], f[2], d, f[3], (data.colour as Color).darkened(0.35))
	art.draw(self, f[0], f[1], f[2], Vector2.ZERO, f[3], Color(0.8, 1.0, 1.2, 0.72) if data.get("ghost", false) else Color.WHITE)
	if kind == "gatekeeper":
		_draw_gate()
	if st == "dizzy":
		for i in 3:
			var a := steps * 0.12 + TAU * i / 3.0
			draw_rect(Rect2(Vector2(cos(a) * 11.0, -size.y - 5 + sin(a) * 3.0).round(), Vector2(2, 2)), BlaFx.GOLD)


## A door of iron on the arm; down and open while it strikes and rests.
func _draw_gate() -> void:
	var closed := st in ["move", "warn", "sleep"]
	var x := facing * (11 if closed else 4)
	var y := -34 if closed else -24
	var r := Rect2(x - 3, y, 7, 32 if closed else 24)
	draw_rect(r.grow(1), Color("#161a28"))
	draw_rect(r, Color("#8a96b0"))
	draw_rect(Rect2(r.position + Vector2(5 if facing > 0 else 0, 0), Vector2(2, r.size.y)), Color("#dfe8f4"))
	draw_rect(Rect2(r.position + Vector2(1, r.size.y * 0.42), Vector2(5, 4)), Color("#f0c050"))
	draw_rect(Rect2(r.position.x, r.position.y, 7, 2), Color("#f0c050"))
