class_name MapMote
extends PntBeast
## Mote, the lamp of the ferry, as she is seen: large eyes with lids, brows, feelers, a lamp that shines as she feels. Her moods are numbers in data/mote.json.
##   var skin := MapMote.wear(scene.mote)                  a PntSkin of art/mote; every mood by itself from the fight
##   MapMote.of(skin).feels("offended", 200)               for a talk: so many steps, 0: until the next one;  .feels("") ends it
##   MapMote.of(skin).looks_away = true                    she turns her back on him, whatever she feels

signal felt(mood: String)

const TALL: float = 0.40                   # body heights of the hero from her lowest ribbon to her hood
const WAVE: Vector2 = Vector2(26.0, 46.0)  # her upper wings go up and down round this, by so many degrees

static var _book: Dictionary = {}

var who: CmbMote
var now: String = "calm"
var looks_away: bool = false
var light: float = 1.0
var talking: bool = false
var skin: PntSkin = null
var _left: int = 0
var _held: bool = false                    # a mood somebody asked for: the fight does not take it away
var _beat: float = 0.0
var _hero_hp: int = -1
var _quiet: int = 0
var _foes: int = 0


static func book() -> Dictionary:
	if _book.is_empty():
		_book = JSON.parse_string(FileAccess.get_file_as_string(MapFoe.at_home("data/mote.json")))
	return _book


static func wear(mote: CmbMote, folder: String = "") -> PntSkin:
	var skin_ := PntSkin.wear(mote, folder if folder != "" else MapFoe.at_home("art/mote"), mote.hero.feel.size.y * TALL if mote.hero != null else 96.0)
	if skin_ == null:
		return null
	var me := MapMote.new(skin_.fig, skin_.body.solve)
	me.who = mote
	me.skin = skin_
	skin_.beast = me
	if CmbCounter.current != null:
		CmbCounter.current.reached.connect(func(_r: Dictionary) -> void: me._when("a chain of 10"))
	mote.threw.connect(func(_kind: String) -> void: me._when("throws a spark"))
	return skin_


static func of(skin_: PntSkin) -> MapMote:
	return skin_.beast as MapMote if skin_ != null else null


func feels(mood: String, steps_: int = 0) -> void:
	if mood != "" and not (book().moods as Dictionary).has(mood):
		push_warning("MapMote: she has no mood \"%s\", only %s" % [mood, ", ".join((book().moods as Dictionary).keys())])
		return
	_held = mood != ""
	_takes(mood if mood != "" else "calm", steps_ if steps_ > 0 else (1 << 30 if _held else 1))


func _takes(mood: String, steps_: int) -> void:
	if mood != now:
		felt.emit(mood)
	now = mood
	_left = steps_


## Something of the fight: a stronger feeling is not taken away by a weaker one.
func _when(what: String) -> void:
	var one: Array = book().when.get(what, [])
	if one.is_empty() or _held:
		return
	var moods: Dictionary = book().moods
	if one[0] == now or int(moods[one[0]].rank) >= int(moods[now].rank):
		_takes(one[0], maxi(int(one[1]), _left if one[0] == now else 0))


func knows(_clip: String) -> bool:
	return true


## What she notices in this step.
func _notices() -> void:
	_left -= 1
	if _left <= 0 and now != "calm":
		_held = false
		_takes("calm", 1)
	if who == null or not is_instance_valid(who.hero):
		return
	var h := float(who.hero.feel.size.y)
	var standing := 0
	var near := false
	for f in CmbFoe.all:
		if f.st == "dead":
			continue
		standing += 1
		var way := f.position.x - who.hero.position.x
		near = near or absf(way) < h * float(book().near)
		if f.st == "warn" and way * who.hero.facing < 0.0 and absf(way) < h * 2.5:
			_when("a foe behind him is about to strike")
	if near:
		_when("a foe is near")
	if _hero_hp >= 0 and who.hero.hp < _hero_hp:
		_when("he was hit")
	if standing == 0 and _foes > 0:
		_when("the last one fell")
	if standing > 0 and who.hero.hp * 4 <= who.hero.feel.max_hp:
		_when("nearly beaten")
	_hero_hp = who.hero.hp
	_foes = standing
	_quiet = 0 if standing > 0 or now != "calm" else _quiet + 1
	if _quiet > int(book().after["nothing happens"]):
		_quiet = 0
		_when("nothing happens")


func step(state: Dictionary, how: Dictionary, running: bool) -> void:
	if running:
		life += 1
		_notices()
	if how.facing != _facing:
		_facing = how.facing
		if _k.has("yaw"):
			_k.yaw[0] = 180.0 - float(_k.yaw[0])
			_k.yaw[1] = -float(_k.yaw[1])
	face = now
	var m: Dictionary = book().moods[now]
	var v: Vector2 = state.vel if state.get("vel") is Vector2 else Vector2.ZERO
	var fast := clampf(v.length() / 7.0, 0.0, 1.0)
	var shine := float(state.get("flash_soft", 0)) / 10.0
	if running:
		_beat += lerpf(0.40, 0.66, maxf(fast, shine)) * _to("quick", m.quick, 0.1, 0.7, running)
	var shake: float = float(m.shake) * sin(life * 1.9)
	var up := WAVE.x + WAVE.y * sin(_beat)              # upper wings lead, the lower ones follow
	var late := 12.0 + 38.0 * sin(_beat - 0.9)
	var bend := 24.0 * cos(_beat)
	var away := 118.0 if looks_away else float(m.away)
	var yaw := _to("yaw", 46.0 + away * 0.6, 0.10, 0.72, running)
	var tip := _to("tip", clampf(v.x * _facing * 3.4, -26.0, 34.0), 0.10, 0.75, running)
	var nod := _to("nod", m.nod, 0.14, 0.68, running)
	var look := _to("look", away * 0.55 + 7.0 * sin(life * 0.023) + 4.0 * sin(life * 0.051), 0.08, 0.78, running)
	var tilt := _to("tilt", float(m.get("tilt", 0.0)) + 3.0 * sin(life * 0.031), 0.10, 0.74, running)
	var lamp := _to("lamp", -tip * 0.9 + 7.0 * sin(life * 0.07) + nod * 0.4, 0.05, 0.90, running)
	var feel := _to("feel", m.feelers, 0.10, 0.80, running)
	var lids := _to("lids", m.lids, 0.24, 0.60, running)
	var brows := _to("brows", m.brows, 0.20, 0.62, running)
	var wide := _to("wide", m.mouth[0], 0.3, 0.55, running)
	var open := _to("open", float(m.mouth[1]) + (1.3 * absf(sin(life * 0.33) * sin(life * 0.13 + 1.0)) if talking or skin != null and skin.body.talks else 0.0), 0.4, 0.5, running)
	var arms := _to("arms", m.get("arms", 0.0), 0.14, 0.68, running)
	light = _to("light", float(m.light) * (1.0 + 0.05 * sin(life * 0.13)) + 0.9 * shine, 0.16, 0.62, running)
	var high := _to("high", float(m.high) + float(m.get("bob", 0.0)) * 0.05 * sin(life * 0.24), 0.12, 0.70, running) + 0.035 * sin(_beat - 1.2)
	var shut := clampf(lids + sin(PI * clampf(fposmod(life, 210.0) / 9.0, 0.0, 1.0)), 0.0, 1.0)
	var body := Basis(Vector3.BACK, deg_to_rad(-tip)) * PntSolve.heading(yaw)
	var turns := {"head": rx(nod + 4.0 * sin(life * 0.031)) * ry(-look) * rz(tilt + 2.0 * shake), "lamp": rx(lamp)}
	for s: Array in [["l", 1.0], ["r", -1.0]]:
		turns["wing_" + s[0]] = rz(up * s[1]) * ry(-14.0 * s[1] * cos(_beat)) * rx(-16.0)
		turns["wing_%s_tip" % s[0]] = rz(-bend * s[1])
		turns["low_" + s[0]] = rz(late * s[1]) * ry(16.0 * s[1])
		turns["low_%s_tip" % s[0]] = rz(-bend * 0.7 * s[1])
		turns["feeler_" + s[0]] = rx(-8.0 - tip * 0.5 - feel * 0.5 + 6.0 * sin(life * 0.09 + s[1])) * rz((minf(feel, 0.0) * 0.9 + maxf(feel, 0.0) * 0.35 - 4.0 + 5.0 * sin(life * 0.063 + s[1]) + 7.0 * shake) * s[1])
		turns["lid_" + s[0]] = rx(lerpf(-44.0, 48.0, shut)) * rz(11.0 * brows * s[1])
		turns["brow_" + s[0]] = rz(24.0 * brows * s[1])
		turns["arm_" + s[0]] = rx(-34.0 * arms + 4.0 * sin(life * 0.08)) * rz(14.0 * arms * s[1])
		turns["hand_" + s[0]] = rz(-48.0 * arms * s[1]) * rx(-50.0 * arms)
	_set_all(body, middle + Vector3(0.004 * shake, high, 0), turns, {"lamp": 1.0 + 0.16 * shine})
	_shape("mouth", Vector3(wide, maxf(open, 0.2), 1.0))
	if skin != null:
		_shines()


## The mouth is a small ball: wide, high.
func _shape(bone: String, by: Vector3) -> void:
	var b: int = fig.id.get(bone, -1)
	if b >= 0:
		solve.turn[b] = solve.turn[b] * Basis.from_scale(by)


## The glow of the kit behind her follows her light.
func _shines() -> void:
	for n in skin.get_children():
		if n is Sprite2D and (n as Sprite2D).texture is GradientTexture2D:
			(n as Sprite2D).modulate.a = clampf(0.55 * light, 0.1, 1.2)
			(n as Sprite2D).scale = Vector2.ONE * skin.tall * (2.0 + 1.1 * light) / 96.0
			return
