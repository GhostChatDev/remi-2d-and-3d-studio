extends SceneTree
## Counts pixels: how much of the fighters and of their faces the light of a blow covers, step by step. Needs a screen:
##   xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy --resolution 480x270 -s games/arena/tools/measure_hits.gd -- <file.json> [stage]
## Each step is drawn with and without the sparks, and without each fighter; the differences are the sparks and the fighters.

const STEPS: int = 10
const SEEN: float = 0.10              ## change of a colour, 0..1, that counts as covered
const FACE_M: float = 0.10            ## radius of a face, metres
## attacker, other one, move, how it lands
const CASES: Array = [["tove", "idris", "jab", "hit"], ["tove", "idris", "cross_hook", "hit"], ["orso", "nima", "slab", "hit"],
	["tove", "idris", "super", "hit"], ["idris", "tove", "palm", "counter"], ["orso", "tove", "pick", "counter"], ["tove", "nima", "cross", "block"], ["orso", "idris", "slab", "block"]]

var fight: ArnFight


func _initialize() -> void:
	_run.call_deferred()


func _picture() -> Image:
	RenderingServer.force_draw(false)
	var g: Image = root.get_texture().get_image()
	g.convert(Image.FORMAT_RGB8)
	return g


static func _differs(a: PackedByteArray, b: PackedByteArray, i: int) -> bool:
	return maxi(maxi(absi(a[i] - b[i]), absi(a[i + 1] - b[i + 1])), absi(a[i + 2] - b[i + 2])) > SEEN * 255.0


func _run() -> void:
	RenderingServer.render_loop_enabled = false
	var args := OS.get_cmdline_user_args()
	var out: Array[Dictionary] = []
	for row: Array in CASES:
		out.append(await _case(row, args[1] if args.size() > 1 else "temple"))
		print(out[-1])
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	file.store_string(JSON.stringify(out))
	file.close()
	quit()


func _case(row: Array, stage: String) -> Dictionary:
	if fight != null:
		fight.free()
	var ids: Array[String] = [row[0], row[1]]
	fight = ArnFight.make(ids, [0, 0], ArnStage.make(stage), 3, 1, 60, false)
	fight.short = true
	root.add_child(fight)
	fight.demo = true
	fight.tick(0, 0)
	var a: FightBody = fight.sim.fighters[0]
	var b: FightBody = fight.sim.fighters[1]
	a.x = -450
	b.x = 450
	a.meter = 1000
	fight.sim.rules.neutral_guard = row[3] == "block"
	fight.tick(0, 0)
	fight.camera.reset(fight.sim)
	if row[3] == "counter":
		var slow: FightMove = null
		for m in b.data.moves:
			if m.kind == FightMove.Kind.NORMAL and m.level != FightMove.Level.THROW and (slow == null or m.startup > slow.startup):
				slow = m
		FightAct.start(fight.sim, b, slow.index, true)
	FightAct.start(fight.sim, a, a.data.get_move(row[2]).index, true)
	fight.sim.flash = 0
	var heard: Array[Dictionary] = []
	fight.said.connect(func(e: Dictionary) -> void:
		if e.id in ["hit", "counter", "block"]:
			heard.append(e))
	for i in 60:
		if not heard.is_empty():
			break
		fight.tick(0, 0)
		fight.display()
	var covers: Array[float] = []
	var faces: Array[float] = []
	var hue := Vector3.ZERO
	for i in STEPS:
		await process_frame                            # the bones reach the picture
		var c: Dictionary = _count()
		covers.append(c.cover)
		faces.append(c.face)
		hue += c.hue
		fight.tick(0, 0)
		fight.display()
	hue /= maxf(1.0, hue.x + hue.y + hue.z)
	return {"case": " ".join(row), "landed": heard[0].id if not heard.is_empty() else "", "level": heard[0].level if not heard.is_empty() else 0, "cover": covers, "face": faces, "red": hue.x, "blue": hue.z}


## Parts 0..1 that are covered now: of the fighter that is covered more, and of the face that is covered more.
func _count() -> Dictionary:
	var with: PackedByteArray = _picture().get_data()
	for part: Node3D in [fight.fx._glow, fight.fx._matter]:      # its lamp stays on: light on a body covers nothing
		part.visible = false
	var plain: Image = _picture()
	var bare: PackedByteArray = plain.get_data()
	var size: Vector2i = plain.get_size()
	var scale: Vector2 = Vector2(size) / fight.get_viewport().get_visible_rect().size
	var on_picture := func(p: Vector3) -> Vector2: return fight.camera.unproject_position(p) * scale
	var out: Dictionary = {"cover": 0.0, "face": 0.0, "hue": Vector3.ZERO}
	for who in 2:
		var actor: ArnActor = fight.actors[who]
		actor.visible = false
		var gone: PackedByteArray = _picture().get_data()
		actor.visible = true
		var box := Rect2(on_picture.call(actor.body.joint("hips")), Vector2.ZERO)
		for p in actor.outline():
			box = box.expand(on_picture.call(p))
		box = box.grow_individual(size.y * 0.04, size.y * 0.04, size.y * 0.04, 2)
		var face: Vector2 = on_picture.call(actor.body.joint("head"))
		var near: float = face.distance_to(on_picture.call(actor.body.joint("head") + fight.camera.global_basis.x * FACE_M))
		var body: int = 0
		var lit: int = 0
		var head: int = 0
		var head_lit: int = 0
		for y in range(maxi(0, int(box.position.y)), mini(size.y, int(box.end.y))):
			for x in range(maxi(0, int(box.position.x)), mini(size.x, int(box.end.x))):
				var i: int = (y * size.x + x) * 3
				if not _differs(gone, bare, i):
					continue
				var on: bool = _differs(with, bare, i)
				body += 1
				lit += int(on)
				if Vector2(x, y).distance_squared_to(face) < near * near:
					head += 1
					head_lit += int(on)
		out.cover = maxf(out.cover, float(lit) / maxi(body, 1))
		out.face = maxf(out.face, float(head_lit) / maxi(head, 1))
		if who == 1:
			out.hue = _hue(with, bare, size, box)
	for part: Node3D in [fight.fx._glow, fight.fx._matter]:
		part.visible = true
	return out


## The colour of all the light that was added in and around a box.
static func _hue(with: PackedByteArray, bare: PackedByteArray, size: Vector2i, box: Rect2) -> Vector3:
	var out := Vector3.ZERO
	for y in range(maxi(0, int(box.position.y) - 15), mini(size.y, int(box.end.y))):
		for x in range(maxi(0, int(box.position.x) - 15), mini(size.x, int(box.end.x) + 15)):
			var i: int = (y * size.x + x) * 3
			if _differs(with, bare, i):
				out += Vector3(maxi(0, with[i] - bare[i]), maxi(0, with[i + 1] - bare[i + 1]), maxi(0, with[i + 2] - bare[i + 2])) / 255.0
	return out
