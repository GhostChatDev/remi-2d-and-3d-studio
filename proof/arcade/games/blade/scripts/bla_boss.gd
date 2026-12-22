class_name BlaBoss
extends ActBoss
## The three wardens and Vesper, from data. Every one has four patterns and more, a warning for each, and one last move under a
## third of the health. A blow with the skill of the right warden ("weak") counts double and stops what the boss was doing.

signal broken_open                   # hit by its weakness

const OPEN_REST: int = 260           # steps until the weakness stops it again
const ALL: Dictionary = {
	"brasko": {"name": "BRASKO", "title": "WARDEN OF THE FOUNDRY", "sheet": "brasko", "hp": 230, "size": Vector2i(30, 52), "damage": 2, "speed": 0.7, "stay": 56, "rest": 34, "weak": "gale", "skill": "anvil", "colour": Color("#ffb040"), "seed": 5,
		"patterns": {
			"swing": {"type": "swing", "clip": "sword_3", "warn": 34, "recover": 38, "active": 8, "lunge": 1.6, "damage": 3, "box": Rect2i(-10, -56, 74, 56), "arc": 66.0},
			"quake": {"type": "quake", "clip": "overhead", "warn": 32, "recover": 40, "steps": 38, "shock": 34, "damage": 3},
			"roll": {"type": "roll", "clip": "run", "warn": 38, "speed": 3.7, "steps": 120, "dizzy": 84, "recover": 24, "damage": 3},
			"coals": {"type": "lob", "clip": "projectile", "warn": 32, "count": 3, "spread": 62.0, "shots": 2, "every": 26, "steps": 48, "recover": 36, "shot": {"size": 9, "clip": "ember", "damage": 2}},
			"heart": {"type": "heart", "clip": "overhead", "warn": 46, "beats": 5, "every": 34, "recover": 70, "damage": 3}},
		"phases": [{"from": 1.0, "order": ["swing", "coals", "quake", "roll"], "rest": 34}, {"from": 0.66, "order": ["quake", "swing", "roll", "coals", "quake"], "rest": 24, "speed": 0.9}, {"from": 0.33, "order": ["heart", "swing", "roll", "quake", "coals"], "rest": 18, "speed": 1.1}]},
	"ilvane": {"name": "ILVANE", "title": "WARDEN OF THE HIGH WIND", "sheet": "ilvane", "hp": 210, "size": Vector2i(20, 42), "flies": true, "damage": 2, "speed": 1.3, "stay": 84, "rest": 30, "weak": "rush", "skill": "gale", "colour": Color("#d84a78"), "seed": 7,
		"patterns": {
			"dive": {"type": "dive", "clip": "flying_kick", "warn": 28, "speed": 5.0, "steps": 44, "recover": 42, "damage": 2},
			"needles": {"type": "fan", "clip": "projectile", "warn": 30, "count": 5, "spread": 66.0, "shots": 2, "every": 24, "recover": 34, "shot": {"speed": 2.5, "size": 6, "clip": "needle"}},
			"skim": {"type": "skim", "clip": "dash", "warn": 32, "speed": 5.4, "recover": 44, "damage": 3},
			"gale": {"type": "gale", "clip": "super_pose", "warn": 34, "steps": 110, "push": 1.15, "every": 26, "recover": 40, "shot": {"speed": 2.3, "size": 6, "clip": "needle"}},
			"storm": {"type": "storm", "clip": "dash", "warn": 44, "lines": 6, "every": 30, "recover": 84, "damage": 3}},
		"phases": [{"from": 1.0, "order": ["needles", "dive", "skim"], "rest": 32}, {"from": 0.66, "order": ["gale", "dive", "needles", "skim", "dive"], "rest": 22}, {"from": 0.33, "order": ["storm", "needles", "skim", "gale", "dive"], "rest": 16, "speed": 1.6}]},
	"mirelle": {"name": "MIRELLE", "title": "WARDEN OF THE GLASS GARDEN", "sheet": "mirelle", "hp": 210, "size": Vector2i(18, 44), "damage": 2, "speed": 0.8, "stay": 74, "rest": 32, "weak": "anvil", "skill": "rush", "colour": Color("#b8f0ff"), "seed": 3,
		"patterns": {
			"step": {"type": "blink", "clip": "palm", "warn": 20, "steps": 26, "away": 34, "active": 7, "lunge": 2.2, "recover": 44, "box": Rect2i(0, -40, 38, 34), "damage": 2},
			"shards": {"type": "ring", "clip": "super_pose", "warn": 32, "count": 10, "shots": 2, "every": 24, "turn": 18.0, "recover": 38, "shot": {"speed": 1.9, "size": 6, "clip": "shard"}},
			"ray": {"type": "beam", "clip": "projectile", "warn": 40, "active": 26, "high": 12, "recover": 40, "damage": 3},
			"copies": {"type": "copies", "clip": "dash", "warn": 26, "count": 2, "recover": 30},
			"facets": {"type": "facets", "clip": "super_pose", "warn": 48, "steps": 150, "arms": 4, "every": 9, "turn": 11.0, "recover": 88, "shot": {"speed": 1.7, "size": 6, "clip": "shard"}}},
		"phases": [{"from": 1.0, "order": ["shards", "step", "ray"], "rest": 34}, {"from": 0.66, "order": ["copies", "step", "ray", "step", "shards"], "rest": 24}, {"from": 0.33, "order": ["facets", "step", "copies", "ray", "step"], "rest": 16, "speed": 1.1}]},
	"vesper": {"name": "VESPER", "title": "WHO ATE THE MORNING", "sheet": "vesper", "hp": 280, "size": Vector2i(20, 46), "damage": 2, "speed": 1.1, "stay": 60, "rest": 28, "weak": "", "skill": "", "colour": Color("#ff7a4a"), "seed": 11,
		"patterns": {
			"cut": {"type": "swing", "clip": "sword_1", "warn": 26, "active": 8, "lunge": 3.6, "recover": 32, "damage": 3, "box": Rect2i(-6, -46, 60, 44), "arc": 58.0},
			"waves": {"type": "waves", "clip": "sword_2", "warn": 28, "shots": 3, "every": 20, "recover": 36, "damage": 2},
			"pillars": {"type": "pillars", "clip": "sword_up", "warn": 40, "count": 5, "gap": 46.0, "recover": 34, "damage": 3},
			"fall": {"type": "quake", "clip": "sword_air", "warn": 28, "steps": 34, "shock": 40, "recover": 36, "damage": 3},
			"step": {"type": "blink", "clip": "sword_2", "warn": 18, "steps": 22, "away": 38, "active": 7, "lunge": 2.4, "recover": 36, "box": Rect2i(0, -44, 48, 40), "damage": 3},
			"skim": {"type": "skim", "clip": "dash", "warn": 26, "speed": 6.0, "recover": 40, "damage": 3},
			"last": {"type": "last_light", "clip": "super_pose", "warn": 60, "sweeps": 4, "every": 62, "recover": 110, "damage": 4}},
		"phases": [{"from": 1.0, "order": ["cut", "waves", "pillars", "fall"], "rest": 28}, {"from": 0.7, "order": ["step", "cut", "skim", "waves", "pillars"], "rest": 20, "speed": 1.4}, {"from": 0.33, "order": ["last", "step", "fall", "waves", "skim", "cut", "pillars"], "rest": 14, "speed": 1.6}]},
}

var fx: BlaFx = null
var arena: Rect2i = Rect2i()         # px, the floor is its lower edge
var open_rest: int = 0
var last_hit: String = ""


static func create(which: String) -> BlaBoss:
	BlaMoves.sign_in()
	var b := BlaBoss.new()
	b.setup(which, REST_BOSS.merged(ALL[which], true))
	b.dice.seed = ALL[which].seed
	if (ALL[which].patterns as Dictionary).has("last"):
		b.add_child(BlaBlaze.make(b))
	return b


func sheet() -> SprSheet:
	return SprSheet.open("res://games/blade/art/" + data.sheet)


func take(hit: Dictionary) -> String:
	var right_one: bool = data.weak != "" and hit.get("name", "") == data.weak
	var again := hit
	if right_one:
		again = hit.duplicate()
		again.damage = int(hit.damage) * 2
	last_hit = hit.get("name", "")
	var result := super(again)
	if result == "hit":
		if right_one and open_rest <= 0 and hp > 0 and st in ["move", "warn", "attack", "recover"]:
			open_rest = OPEN_REST
			stagger(70)
			ActJuice.flash(0.35, data.colour)
			broken_open.emit()
	return result


func go(to: String) -> void:
	if to in ["change", "dead", "dizzy", "recover"]:       # whatever it was doing, it is solid again
		ghost = false
		visible = true
		hurt.on = to != "dead"
	if size != Vector2i(data.size):
		size = data.size
	super(to)


func _think() -> void:
	open_rest = maxi(open_rest - 1, 0)
	super()
	if flies() and st in ["recover", "stun", "dizzy"] and not on_floor and st != "dizzy":
		vel.y = 0.0


func ghost_step(every: int = 3) -> void:
	if fx != null and steps % every == 0:
		fx.ghost_of(sheet(), position, frame(), data.colour)


func frame() -> Array:
	var s := state()
	var clip: String = s.clip
	var phase: String = s.phase
	var art := sheet()
	if clip in ["hook", "hit_mid", "shoulder"] and not art.has(clip):
		clip = "idle"
	if flies() and clip in ["idle", "walk_f"] and art.has("fall"):
		clip = "fall"
	return [clip, phase, s.t, facing < 0]


func show_picture() -> void:
	if fx != null and st == "attack" and pattern.type in ["dive", "skim", "quake", "swoop"]:
		ghost_step()
	super()


func _draw() -> void:
	if st in ["warn", "attack"]:
		BlaMoves.mark(self, pattern, clampf(float(t) / int(pattern.get("warn", 24)), 0.0, 1.0) if st == "warn" else 1.0)
	super()


func draw_shape() -> void:
	if fx == null:
		return
	var f := frame()
	var art := sheet()
	var shift := Vector2.ZERO
	if st == "dead":
		shift.x = 2 if t / 2 % 2 == 0 else -2
	if _flash > 2 or (st == "change" and t / 4 % 2 == 0) or (st == "dead" and t / 5 % 2 == 0):
		fx.white(art).draw(self, f[0], f[1], f[2], shift, f[3])
		return
	if st == "attack" and pattern.type == "roll":          # head over heels, a quarter turn at a time
		draw_set_transform(Vector2(0, -20), facing * (t / 4 % 4) * PI * 0.5, Vector2.ONE)
		art.draw(self, "dizzy" if art.has("dizzy") else f[0], "loop", 0.3, Vector2(0, 24), f[3])
		draw_set_transform(Vector2.ZERO)
		return
	if st == "warn" and t / 3 % 2 == 0:
		for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, -1)]:
			fx.white(art).draw(self, f[0], f[1], f[2], d, f[3], Color("#ff5a6c"))
	elif phase == 2 and steps % 4 < 2:
		fx.white(art).draw(self, f[0], f[1], f[2], Vector2(0, -1), f[3], Color(data.colour, 0.6))
	art.draw(self, f[0], f[1], f[2], shift, f[3])
	if st == "dizzy":
		for i in 5:
			var a := steps * 0.1 + TAU * i / 5.0
			draw_rect(Rect2(Vector2(cos(a) * 17.0, -size.y - 7 + sin(a) * 4.0).round(), Vector2(3, 3)), BlaFx.GOLD)


func _die(dir: int) -> void:
	super(dir)
	for c: Variant in children:
		if is_instance_valid(c):
			(c as ActFoe).take({"damage": 99, "dir": 1})
