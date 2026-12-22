class_name FxCloth
extends Node2D
## A coat tail or a cape: 3 to 5 bands between threads (each one an FxRope) that hang side by side on the hip or the neck. Fast, the light
## threads at the back fly higher than the heavy ones in front, so the cloth opens like a fan and shows its lining; then it falls together.
##   in FxStyle:  "loose": [{"kind": "coat", "ramp": ["0b0d1f", "151a3b", "232c5e", "36498a", "5f7fc0"], "lining": ["3b0f1e", "7a1c2a", "b8382e"]}]
##   alone:  as an FxRope: make(), step(), kick()

## Words as in FxRope. top and hem: px across, above and below. bands: colour of each from the back to the front, as places in `ramp`; the last
## ones, `inside`, are its lining. ramp: dark line, shade, body, light, brightest. lining: shade, body, light.
const KINDS: Dictionary = {
	"coat": {"at": "hip", "off": [-3, -1], "way": [-0.6, 1.0], "long": 31.0, "links": 5, "top": 9.0, "hem": 19.0, "bands": [3, 2, 1], "inside": 1, "stiff": 0.35, "air": 0.13, "whip": 1.4, "fan": 0.7},
	"cape": {"at": "neck", "off": [-2, 3], "way": [-0.5, 1.0], "long": 40.0, "links": 7, "top": 8.0, "hem": 22.0, "bands": [3, 2, 1, 2], "inside": 1, "stiff": 0.24, "air": 0.14, "whip": 2.2, "fan": 0.6},
}

var data: Dictionary = {}
var ramp: PackedColorArray = FxStyle.ramp(["0b0d1f", "151a3b", "232c5e", "36498a", "5f7fc0"])
var lining: PackedColorArray = FxStyle.ramp(["3b0f1e", "7a1c2a", "b8382e"])
var tall: float = 1.0
var side: int = 1
var threads: Array[FxRope] = []        # from the back to the front
var _ink := FxInk.new()


static func make(what: Dictionary, how_tall: float = 1.0) -> FxCloth:
	var c := FxCloth.new()
	c.data = (KINDS[what.kind] as Dictionary).merged(what, true)
	c.tall = how_tall
	for id: String in ["ramp", "lining"]:
		if what.has(id):
			c.set(id, FxStyle.ramp(what[id]))
	var n: int = c.data.bands.size() + int(c.data.inside) + 1
	for i in n:
		var k := float(i) / (n - 1)    # 0 at the back, 1 in front
		var t := FxRope.make({"way": [c.data.way[0] * (1.0 - 0.8 * k), c.data.way[1]], "long": c.data.long * (1.0 - 0.18 * absf(k - 0.35)), "links": c.data.links,
				"wide": [2.0, 2.0], "weight": 1.3, "stiff": c.data.stiff, "air": c.data.air * (1.0 + c.data.fan * (1.0 - 2.0 * k)), "end": ""}, how_tall)
		t.turns = 2
		t.visible = false              # only its movement is used
		c.add_child(t)
		c.threads.append(t)
	return c


## Cloth is wide: it swings, it is not thrown up.
func kick(v: Vector2) -> void:
	v.y *= 0.2
	for i in threads.size():
		threads[i].kick(v * (1.0 - 0.5 * i / threads.size()))


func step(root: Vector2, looks: int, ground: float = INF) -> void:
	side = looks
	for i in threads.size():
		threads[i].step(root + Vector2((float(i) / (threads.size() - 1) - 0.5) * float(data.top) * tall * looks, 0), looks, ground)
	for i in range(1, threads.size()):
		_hold(threads[i - 1], threads[i])
	for t in threads:
		for k in t.p.size():
			t.p[k].y = minf(t.p[k].y, ground - 1.0)
	queue_redraw()


## The cloth between two neighbours is only so wide, and they keep their order: the next one hangs in front of this one, or flies under it.
func _hold(a: FxRope, b: FxRope) -> void:
	for k in range(1, a.p.size()):
		var wide := lerpf(data.top, data.hem, float(k) / (a.p.size() - 1)) * tall / (threads.size() - 1)
		var across := (a.p[k] - a.p[k - 1]).normalized().orthogonal() * side
		var d := b.p[k] - a.p[k]
		d += across * maxf(wide * 0.6 - d.dot(across), 0.0)
		b.p[k] = a.p[k] + d.limit_length(wide)


func _draw() -> void:
	if threads[0].p.size() < 3:
		return
	var lines: Array[PackedVector2Array] = []
	for t in threads:
		lines.append(FxInk.smooth(t.p, 2))
	var outside: int = data.bands.size()
	for i in range(lines.size() - 2, -1, -1):              # the front first: the back one is nearest to us
		if i >= outside:
			_ink.band(lines[i], lines[i + 1], lining[1])
			continue
		_ink.band(lines[i], lines[i + 1], ramp[data.bands[i]])
	_ink.line_around(self, ramp[0])
	_ink.flush(self)
	var hem := PackedVector2Array()                        # a light edge along the hem of the outside
	for i in outside + 1:
		hem.append(lines[i][-1])
	for i in hem.size() - 1:
		_ink.quad(hem[i], hem[i + 1], hem[i + 1] - Vector2(0, 1), hem[i] - Vector2(0, 1), ramp[mini(data.bands[i] + 1, 4)])
	_ink.flush(self)
