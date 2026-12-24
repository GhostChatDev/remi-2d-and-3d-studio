class_name MapFoeSkin
extends Node2D
## Dresses a foe of this game: its painted figure (art/<looks>), moves of its own, small differences in size and colour, the light of a flitter, and its end as a sheet of paper.
##   MapFoeSkin.dress(foe)        MapFoe.put and MapFoeCrowd.come do it
## The warnings before a blow, health and numbers are painted by WldSigns, put into the scene of the fight.

const FLASH: float = 0.25                  # of the white that the kit gives a body that is hit
const UNLIKE: float = 0.075                # so much larger or smaller than its kind
const TINTS: Array[Color] = [Color(1, 1, 1), Color(0.88, 0.93, 1.06), Color(1.08, 0.96, 0.90), Color(0.94, 0.88, 0.98), Color(1.03, 1.02, 0.94)]
const DRAINS: Vector2 = Vector2(5, 20)     # steps after its last blow in which the colours run out
const TEARS: int = 11                      # step in which a heavy blow has torn it
const BURNS: Vector2 = Vector2(15, 51)     # steps in which it burns
const APART: float = 0.0085                # body heights a step the halves go apart
const LINE: float = 2.1                    # px of its dark outline, the kit draws half as much
const BY_NIGHT: float = 0.80
const GLOW: Color = Color(1.0, 0.74, 0.36)

static var _shader: Shader = null

var foe: MapFoe
var skin: PntSkin
var paper: ShaderMaterial
var tint: Color = Color.WHITE
var glow: Sprite2D = null
var halves: Array[Node2D] = []
var bits: MapFoeScraps = null
var _no_leaves: PntLeaves = PntLeaves.new()


static func dress(f: MapFoe) -> MapFoeSkin:
	PntSkin.flash_most = minf(PntSkin.flash_most, FLASH)
	var me := MapFoeSkin.new()
	me.name = "dress"
	me.foe = f
	var folder := MapFoe.at_home("art/" + str(f.data.looks))
	var like := 1.0 + UNLIKE * (2.0 * f.nature - 1.0) * (0.0 if f.leads() else 1.0)
	var figure := PntFigure.open(folder)
	me.skin = PntSkin.wear(f, folder, f.hero_px * float(f.manner.get("figure", 0.8)) / float(figure.marks.get("crown", 1.0)) * like)
	f.self_modulate.a = 0.0
	if me.skin == null:
		return null
	me.skin.beast = MapFoeFlitter.new(me.skin.fig, me.skin.body.solve, f) if f.flies() else MapFoeNibbler.new(me.skin.fig, me.skin.body.solve, f)
	me._room_and_line()
	me._own_shader()
	me.tint = TINTS[int(f.nature * 97.0) % TINTS.size()] if not f.leads() else Color.WHITE
	me._shades()
	me.skin.bars = false                        # WldSigns paints it
	me.skin._leaves = me._no_leaves             # the kit would let leaves fall; ours is a sheet of paper
	if f.flies():
		me._lamp()
	f.add_child(me)
	return me


## The old one's quills need more room than the kit gives a beast, and a crowd needs a line round each of them that is seen at once.
func _room_and_line() -> void:
	var b := skin.body
	if foe.leads():
		b.room = Rect2(-1.35, -1.80, 2.70, 2.25)
		b._px = 0.0
		b._measure()
	b._line.set_shader_parameter("thick", clampf(LINE / b._px, 0.0040, 0.0150))


## The shader of kit paint with two pieces more, see map_foe_paper.gdshaderinc.
static func shader() -> Shader:
	if _shader != null:
		return _shader
	var kit: String = (load("res://kit/paint/pnt_show.gdshader") as Shader).code
	var more: String = (load(MapFoe.at_home("scripts/map_foe_paper.gdshaderinc")) as ShaderInclude).code
	var words := more.get_slice("// --- words", 1).get_slice("// --- fire", 0)
	var fire := more.get_slice("// --- fire", 1)
	_shader = Shader.new()
	_shader.code = kit.replace("float spot(vec2 p) {", words + "\nfloat spot(vec2 p) {").replace("if (ash > 0.0) {", "if (ash > 9.0) {").replace("\tCOLOR = c * COLOR.a;", fire + "\n\tCOLOR = c * COLOR.a;")
	return _shader


func _own_shader() -> void:
	var old := skin.body._show
	paper = old.duplicate()
	paper.shader = shader()
	paper.set_shader_parameter("crumbs", skin.body._px / 240.0)
	skin.body._show = paper
	skin.body.paper.material = paper
	for one: Array in skin._paints:
		if one[0] == skin.body.paper:
			one[1] = paper


## Under the moon their violet would shine on its own: there they are a little darker than the kit makes them.
func _shades() -> void:
	var key: Variant = paper.get_shader_parameter("key_colour")
	var moon := clampf((key.z / maxf(key.x, 0.05) - 1.05) / 0.30, 0.0, 1.0) if key is Vector3 else 0.0
	skin.tone(Color(tint.r, tint.g, tint.b) * lerpf(1.0, BY_NIGHT, moon))


func _lamp() -> void:
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.offsets = PackedFloat32Array([0.0, 0.22, 0.55, 1.0])
	g.gradient.colors = PackedColorArray([Color(GLOW, 0.60), Color(GLOW, 0.24), Color(GLOW, 0.06), Color(GLOW, 0.0)])
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.width = 96
	g.height = 96
	glow = Sprite2D.new()
	glow.texture = g
	glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	glow.material = CanvasItemMaterial.new()
	(glow.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add_child(glow)


func _exit_tree() -> void:
	if is_instance_valid(_no_leaves) and is_queued_for_deletion():
		_no_leaves.free()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_no_leaves):
		_no_leaves.free()


func _physics_process(_delta: float) -> void:
	if skin == null or not is_instance_valid(skin):
		return
	if foe.steps % 10 == 0:
		_shades()
	if glow != null:
		var bug := skin.beast as MapFoeFlitter
		var at := PntSolve.seen(bug.solve.place("body")) * Vector2(skin.tall * skin.body.facing, skin.tall)
		glow.position = at
		glow.scale = Vector2.ONE * skin.tall * (1.5 + 0.55 * bug.light) / 96.0
		glow.modulate.a = clampf(bug.light * float(foe.manner.get("light", 1.0)) * 0.62, 0.0, 1.3)
	if foe.st == "dead":
		_ends()


# --- its end ---------------------------------------------------------------------------------------------------------------------------------------

## The colours run out while it still flies. A heavy blow tears it across, and the halves drift apart; then it burns from below, and scraps go up with the warm air.
func _ends() -> void:
	paper.set_shader_parameter("drain", smoothstep(DRAINS.x, DRAINS.y, foe.t))
	var heavy := foe.hit_weight >= MapFoeMoves.HEAVY or foe.leads()
	if foe.t == TEARS and heavy and halves.is_empty():
		_tear()
	var u := clampf((foe.t - BURNS.x) / (BURNS.y - BURNS.x), 0.0, 1.0)
	if foe.t == int(BURNS.x) and bits == null:
		bits = MapFoeScraps.new()
		foe.get_parent().add_child(bits)
		bits.begin(foe.position - Vector2(0, foe.size.y * 0.45), Vector2(foe.size) * Vector2(0.9, 0.8), foe.hero_px, foe.nature, paper.get_shader_parameter("key_colour"))
		paper.set_shader_parameter("fire_way", Vector2(0.45 * (foe.nature - 0.5), 1.0).normalized())
	if is_instance_valid(bits):
		bits.follow(foe.position - Vector2(0, foe.size.y * 0.45))
	paper.set_shader_parameter("burnt", u)
	for i in halves.size():
		var h := halves[i]
		var m := h.material as ShaderMaterial
		m.set_shader_parameter("burnt", clampf(u * 1.12 - 0.10 * i, 0.0, 1.0))
		m.set_shader_parameter("drain", paper.get_shader_parameter("drain"))
		if ActStep.running():
			h.position += h.get_meta("way")
			h.set_meta("way", (h.get_meta("way") as Vector2) * 0.95 + Vector2(0, 0.10 * skin.tall / 240.0))
			h.rotation += float(h.get_meta("spin"))


func _tear() -> void:
	var push: Vector2 = foe.last_hit.get("push", Vector2(1, 0))
	var across := Vector2(push.x * skin.body.facing, push.y).normalized().rotated(0.30 * (1.0 if foe.nature > 0.5 else -1.0))
	var at := (Vector2(0, -float(skin.fig.marks.get("middle", 0.5)) * 1.0) - skin.body.room.position) / skin.body.room.size
	for one: float in [-1.0, 1.0]:
		var h := PntBody.Paper.new()
		h.texture = skin.body.paper.texture
		h.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var m := paper.duplicate() as ShaderMaterial
		m.set_shader_parameter("side", one)
		m.set_shader_parameter("tear_at", at)
		m.set_shader_parameter("tear_way", across)
		h.material = m
		var holder := Node2D.new()                   # it turns round the middle of the figure, not round a corner of the picture
		holder.position = skin.body.paper.position + skin.body.paper.scale * at * Vector2(skin.body.view.size)
		h.position = -at * Vector2(skin.body.view.size) * skin.body.paper.scale
		h.scale = skin.body.paper.scale
		skin.body.add_child(holder)
		holder.add_child(h)
		var normal := Vector2(-across.y, across.x) * one
		h.set_meta("way", normal * APART * skin.tall)
		h.set_meta("spin", 0.006 * one)
		halves.append(h)
	skin.body.paper.visible = false
