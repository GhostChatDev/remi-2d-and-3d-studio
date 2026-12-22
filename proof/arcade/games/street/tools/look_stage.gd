extends Node2D
## Two fighters of Lantern Row in the training room, for the motion viewer:  kit/look/film.sh suna_lp stage=games/street
## The name before the "_" plays with the buttons, the other one stands. The "blade" of a blow is the limb that strikes.

const NEAR: int = 1000                 # mm between the two for hands
const FEET: int = 1250                 # and for feet
const B: Dictionary = {"lp": [[FightInput.LP, 0, 3]], "hp": [[FightInput.RP, 0, 3]], "lk": [[FightInput.LK, 0, 3]], "hk": [[FightInput.RK, 0, 3]], "low_hp": [[FightInput.DOWN, 0, 12], [FightInput.RP, 6, 3]],
	"sweep": [[FightInput.DOWN, 0, 14], [FightInput.RK, 6, 3]], "walk": [[FightInput.RIGHT, 0, 44]], "jump_kick": [[FightInput.UP, 0, 4], [FightInput.RK, 22, 3]],
	"special": [[FightInput.DOWN, 0, 6], [FightInput.DOWN | FightInput.RIGHT, 3, 3], [FightInput.RIGHT, 6, 6], [FightInput.RP, 8, 3]]}

var who: String = "suna"
var move: String = "lp"
var game: StrMatch
var hands := Hands.new()


class Hands extends LookPlayer:
	var game: StrMatch
	var bones: LookBones
	var sheet: SprSheet
	var frozen: bool = false
	var nothing := Node2D.new()        # these two have no smear at all
	var _limb: Dictionary = {}         # clip -> [end, root of the limb that strikes]

	func look_body() -> CanvasItem:
		return game._bodies[0]

	func look_smear() -> CanvasItem:
		return nothing

	func look_phase() -> String:
		var b := game.sim.fighters[0]
		return b.view().phase if b.state in [FightBody.State.ATTACK, FightBody.State.HOLD] else "loop"

	func look_busy() -> bool:
		return super() or not game.sim.fighters[0].is_free()

	func look_frozen() -> bool:
		return frozen

	func look_camera() -> Vector2:
		var b := game.sim.fighters[0]
		return game._bodies[0].position - game.world(b.x, b.y)

	func look_frame() -> String:
		var v := game.sim.fighters[0].view()
		return str(sheet.numbers(v.clip, v.phase, v.t / 1000.0))

	func look_points() -> Dictionary:
		var b := game.sim.fighters[0]
		var v := b.view()
		var out := bones.points(sheet, v.clip, v.phase, v.t / 1000.0, not b.looks_right)
		if not out.has("tip") and look_phase() != "loop":
			if not _limb.has(v.clip):                        # the end that is farthest out when the blow hits
				var p := bones.points(sheet, v.clip, "active", 0.0)
				_limb[v.clip] = ["hand_l", "elbow_l"]
				for limb: Array in [["hand", "elbow_r"], ["foot_l", "knee_l"], ["foot_r", "knee_r"]]:
					if not p.is_empty() and p[limb[0]].x > p[_limb[v.clip][0]].x:
						_limb[v.clip] = limb
			if out.has(_limb[v.clip][0]):
				out.tip = out[_limb[v.clip][0]]
				out.hand = out[_limb[v.clip][1]]
		for id: String in out:
			out[id] += game._bodies[0].position
		out.feet = game._bodies[0].position
		return out


func look_for(wanted: String) -> void:
	for id: String in StrRoster.IDS:
		for m: String in B:
			hands.moves["%s_%s" % [id, m]] = B[m]
	if hands.moves.has(wanted):
		who = wanted.get_slice("_", 0)
		move = wanted.trim_prefix(who + "_")


func _ready() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(480, 270)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(view)
	var shown := Sprite2D.new()
	shown.texture = view.get_texture()
	shown.centered = false
	shown.scale = Vector2.ONE * get_viewport_rect().size.x / 480.0
	add_child(shown)
	game = StrMatch.make({"ids": [who, "bram" if who != "bram" else "suna"], "stage": "quarry", "practice": true})
	hands.game = game
	hands.sheet = StrArt.sheet(who)
	var job: Dictionary = (load("res://games/street/tools/bake.gd") as GDScript).get_script_constant_map().JOB
	var look: Dictionary = (StrLooks.ALL[who] as Dictionary).duplicate()
	look.id = who
	var body := StrBody.build(look)
	hands.bones = LookBones.make(body, body.pose, Vector2(job.views[""][0], job.views[""][1]), job.height_px / job.body_m)
	view.add_child(game)
	view.add_child(hands.nothing)
	game._bodies[1].add_to_group("look_foe")
	add_child(hands)
	var far: int = {"walk": 3200, "lp": NEAR, "lk": NEAR, "hp": NEAR, "low_hp": NEAR}.get(move, FEET)
	game.sim.fighters[0].x = -far / 2
	game.sim.fighters[1].x = far / 2


func _physics_process(_delta: float) -> void:
	hands.frozen = game.sim.fighters[0].pause > 0 or game.sim.flash > 0
	game.step(hands.bits(), 0)
