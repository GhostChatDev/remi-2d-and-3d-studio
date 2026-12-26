extends SceneTree
## Takes the pictures of Remi, Mote and the toll keeper for the talks from their own figures, one for each mood. Needs a screen (xvfb-run is enough).
##   godot -s res://game/tools/make_faces.gd        ->  faces/remi_glad.webp and so on; again after the figures were painted anew

const SIZE: int = 384
const REMI: Dictionary = {"calm": "calm", "glad": "glad", "worried": "worried", "surprised": "surprised", "angry": "angry", "sad": "sad"}
const MOTE: Dictionary = {"calm": "calm", "glad": "glad", "worried": "scared", "surprised": "curious", "angry": "offended", "sad": "sad"}


func _initialize() -> void:
	_all.call_deferred()


func _all() -> void:
	root.size = Vector2i(64, 64)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://game/faces"))
	for mood: String in REMI:
		await _one("remi", mood, func(on: Node2D) -> Array:
			var s := PntSkin.wear(on, "res://game/art/remi", 560.0)
			s.mood = REMI[mood]
			return [s, Vector2(160, 596)])
	for mood: String in MOTE:
		await _one("mote", mood, func(on: Node2D) -> Array:
			var s := PntSkin.wear(on, "res://game/art/mote", 480.0)
			var me := MapMote.new(s.fig, s.body.solve)
			me.skin = s
			s.beast = me
			me.feels(MOTE[mood])
			return [s, Vector2(196, 560)])
	await _one("fisher", "calm", func(on: Node2D) -> Array:
			return [PntSkin.wear(on, "res://game/art/fisher", 520.0), Vector2(150, 545)])
	await _one("warden", "calm", func(on: Node2D) -> Array:
			return [PntSkin.wear(on, "res://game/art/warden", 520.0), Vector2(130, 575)])
	await _one("toll_keeper", "calm", func(on: Node2D) -> Array:
			return [PntSkin.wear(on, "res://game/art/toll_keeper", 520.0), Vector2(176, 556)])
	for mood: String in REMI:
		await _one("nerin", mood, func(on: Node2D) -> Array:
			var s := PntSkin.wear(on, "res://game/art/nerin", 1040.0)
			s.body.drawn = 1.0                     # her face of few lines, also where it is large
			s.mood = mood
			return [s, Vector2(186, 1098)])
	for mood: String in ["calm", "glad", "worried", "angry"]:         # Moll's portraits lie among the things, like Cobb's
		await _one("moll", mood, func(on: Node2D) -> Array:
			var s := PntSkin.wear(on, "res://game/art/moll", 1000.0)
			s.mood = mood
			return [s, Vector2(176, 950)])
	quit()


func _one(who: String, mood: String, wears: Callable) -> void:
	var view := SubViewport.new()
	view.size = Vector2i(SIZE, SIZE)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var on := Node2D.new()
	view.add_child(on)
	var got: Array = wears.call(on)
	on.position = got[1]
	var s: PntSkin = got[0]
	s.facing = 1.0
	s.light(Color(1.0, 0.97, 0.90), Color(1.0, 0.85, 0.6), Vector2(-0.8, -0.45), Color(0.62, 0.60, 0.74))
	for i in 40:
		await physics_frame
	await RenderingServer.frame_post_draw
	var img := view.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.save_webp(("res://game/things/face_%s_%s.webp" if who == "moll" else "res://game/faces/%s_%s.webp") % [who, mood], true, 0.9)
	view.queue_free()
