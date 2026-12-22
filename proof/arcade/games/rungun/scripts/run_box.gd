class_name RunBox
extends ActSolid
## Crates, sandbags and red barrels: solid, shot to pieces; a barrel takes everybody near it along.

const KINDS: Dictionary = {
	"crate": {"size": Vector2i(24, 24), "hp": 5, "bits": ["bit_wood"]},
	"barrel": {"size": Vector2i(16, 24), "hp": 3, "bits": ["bit_red", "bit_steel"]},
	"sandbags": {"size": Vector2i(38, 18), "hp": 14, "bits": ["bit_wood", "bit_brass"]}}

var kind: String = "crate"
var inside: String = ""            # what falls out
var shown: int = 0                 # steps it stays white after a hit
var fuse: int = -1                 # a barrel that has caught fire


static func put(into: Node, id: String, feet: Vector2, gift: String = "") -> RunBox:
	var b := RunBox.new()
	b.kind = id
	b.size = KINDS[id].size
	b.hp = KINDS[id].hp
	b.inside = gift
	b.position = (feet - Vector2(b.size.x / 2, b.size.y)).round()
	b.z_index = 2
	into.add_child(b)
	return b


func middle() -> Vector2:
	return position + Vector2(size) * 0.5


func strike(damage: int) -> void:
	hp -= damage
	shown = 3
	queue_redraw()
	if hp > 0:
		SndBox.play("run_clank" if kind == "barrel" else "hit_light", middle(), 0.2)
	elif kind == "barrel":
		if fuse < 0:
			hp = 1                     # it burns for a moment first: run!
			fuse = 14
	else:
		_break()


func _physics_process(delta: float) -> void:
	super(delta)
	if not ActStep.running() or not on:
		return
	if shown > 0:
		shown -= 1
		queue_redraw()
	if fuse > 0:
		fuse -= 1
		queue_redraw()
		if fuse == 0:
			_break()
			RunFx.blast(ActBox.NEUTRAL, middle(), 40.0, 8)
			for s in ActWorld.solids.duplicate():       # the next barrel
				if s is RunBox and s != self and s.on and s.rect().grow(24).intersects(rect()):
					s.strike(8)


func _break() -> void:
	on = false
	SndBox.play("run_crash", middle())
	RunFx.scrap(middle(), KINDS[kind].bits, 14, 3.2)
	if kind != "barrel":
		RunFx.dust(position + Vector2(size.x / 2, size.y))
	if inside != "":
		RunPickup.lay(get_parent(), inside, middle())
	broken.emit(self)
	queue_free()


func _draw() -> void:
	var feet := Vector2(size.x / 2, size.y)
	var frame := 0
	if kind == "crate":
		frame = clampi(2 - (hp - 1) / 2, 0, 2)
	elif kind == "barrel":
		frame = fuse / 3 % 2 if fuse > 0 else 0
	RunArt.draw(self, kind, frame, feet, false, 0.0, RunArt.WHITE_HOT if shown > 1 else Color.WHITE)
