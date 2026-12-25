class_name MapWarm
extends Node2D
## Everything a fight in this room will need, once behind the dark curtain: the figures of its foes, the ground under boxes of their width, and every shader.
## Else the first foe of a kind, or the first blow, holds the picture for a moment.

const PICTURES: int = 4                    # so long it stands there, nearly clear
const COVER: float = 0.02

var _left: int = PICTURES
var _paints: Array[Material] = []


static func up(stage: MapStage) -> void:
	var names := foes_of(stage.room)
	var widest := stage.remi.size.x
	var w := MapWarm.new()
	w.name = "warm"
	w.modulate.a = COVER
	w.z_index = 50
	for n: String in names:
		if n == "eel":                                # drawn by code, there is no figure to load
			continue
		var duels := CmbDuel.knows(n)
		var foe: CmbFoe = CmbFoe.called("grunt", MapStage.TALL, CmbDuel.body_of(n)) if duels else MapFoe.called(n, MapStage.TALL)
		widest = maxi(widest, foe.size.x)
		if not duels and MapPaper.KINDS.has(str(foe.data.looks)):          # reckoned, not loaded
			foe.free()
			continue
		var folder := MapFoe.at_home("art/" + (n if duels else str(foe.data.looks)))
		PntFigure.open(folder)
		if DisplayServer.get_name() != "headless":
			var who := Node2D.new()
			w.add_child(who)
			PntSkin.wear(who, folder, 60.0)
		foe.free()
	if not names.is_empty():                          # who moves fast asks with a longer box, who hops over him with one of twice his width
		stage.place.ground.ready_for(range(8, widest * 2 + 9, 8))
	if DisplayServer.get_name() == "headless":        # nothing is painted there
		w.free()
		return
	if not names.is_empty():
		var own := ShaderMaterial.new()
		own.shader = MapFoeSkin.shader()
		w._paints.append(own)
	w._gather(stage.place.get_parent())
	stage.remi.add_child(w)


## The foes that can come here, each kind once.
static func foes_of(room: String) -> Array[String]:
	var out: Array[String] = []
	for beat: Dictionary in MapBeats.all().get(room, []):
		for n: String in beat.get("foes", []):
			if not n in out:
				out.append(n)
	if MapStage.book()[room].has("keeper"):
		out.append(MapStage.book()[room].keeper[0])
	return out


## Every way of painting in the world, each once, also of what is hidden now.
func _gather(from: Node) -> void:
	var seen := {}
	var next: Array[Node] = [from]
	while not next.is_empty():
		var n: Node = next.pop_back()
		next.append_array(n.get_children())
		var m := n.get_indexed(^"material") as Material if n is CanvasItem and n.get_indexed(^"material") is Material else null
		var key: Variant = (m as ShaderMaterial).shader if m is ShaderMaterial else m
		if key != null and not seen.has(key):
			seen[key] = true
			_paints.append(m)
	for m in _paints:
		var p := Polygon2D.new()
		p.polygon = PackedVector2Array([Vector2.ZERO, Vector2(3, 0), Vector2(0, 3)])
		p.material = m
		add_child(p)


func _process(_delta: float) -> void:
	_left -= 1
	if _left <= 0:
		queue_free()
