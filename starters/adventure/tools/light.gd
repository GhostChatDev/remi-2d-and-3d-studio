extends SceneTree
## The light, looked at: a grey ball, a metal ball, a skin ball and the hero turn slowly on the island, in the running game. Needs a screen (server: xvfb-run -a in front).
##   godot --fixed-fps 60 --resolution 1280x720 -s tools/light.gd -- look=finished             -> shots/light_finished_0.png ... 7, one for each eighth of a turn, and _face, _far
##   ... model=res://art/thing.glb     that one instead of the hero       move=run at=0.12   in this move, so many seconds in
##         turn=48   so many pictures of one turn, for a film
## Judge: no black shade; the grey ball goes softly from light to shade; the metal ball shows a window; skin goes red, not grey; one light in each eye.

const HIGH: float = 0.42                 # radius of a ball, metres
var said: Dictionary = {"look": "toon", "model": "", "turn": "8", "sky": "day", "move": "idle", "at": "0"}


func _initialize() -> void:
	for word in OS.get_cmdline_user_args():
		if "=" in word:
			said[word.get_slice("=", 0)] = word.get_slice("=", 1)
	_go.call_deferred()


func _ball(material: Material, at: Vector3) -> Node3D:
	var holds := Node3D.new()
	var ball := MeshInstance3D.new()
	ball.mesh = SphereMesh.new()
	(ball.mesh as SphereMesh).radius = HIGH
	(ball.mesh as SphereMesh).height = HIGH * 2.0
	ball.mesh.surface_set_material(0, material)
	holds.add_child(ball)
	holds.position = at + Vector3(0, HIGH, 0)
	return holds


func _stuff(name_: String, colour: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = name_
	m.albedo_color = colour
	m.roughness = rough
	m.metallic = metal
	return m


func _shot(what: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://shots/light_%s_%s.png" % [said.look, what])
	RenderingServer.render_loop_enabled = false


func _go() -> void:
	DirAccess.make_dir_absolute("res://shots")
	FileAccess.open("res://shots/.gdignore", FileAccess.WRITE)
	GameData.LOOK = said.look
	GameData.SKY = said.sky
	var game: GameMain = load("res://game/main.tscn").instantiate()
	root.add_child(game)
	game.mode = "show"
	for foe in get_nodes_in_group("foes"):
		foe.queue_free()
	for cam in game.find_children("*", "GameCamera", true, false):
		cam.queue_free()
	var stage := Node3D.new()
	game.land.add_child(stage)
	stage.position = GameMain.hero.position + Vector3(3.0, 0.0, 2.6)
	var who := GameMain.hero.model
	if said.model != "":
		who = (load(said.model) as PackedScene).instantiate()
		GameToon.dress(who)
		GameMain.hero.hide()
		for player: AnimationPlayer in who.find_children("*", "AnimationPlayer", true, false):
			if player.has_animation(said.move):
				player.play(said.move)
				player.advance(float(said.at))
				player.pause()
	else:
		GameMain.hero.set_physics_process(false)
		GameMain.hero.show_move("idle", 0.0)
		who.get_parent().remove_child(who)
	stage.add_child(who)
	var balls: Array[Node3D] = []
	for one: Array in [[_stuff("cloth", Color(0.5, 0.5, 0.5), 0.9, 0.0), -1.0], [_stuff("steel", Color(0.75, 0.77, 0.8), 0.25, 1.0), 1.0], [_stuff("skin", Color("#f0b48c"), 0.5, 0.0), 1.95]]:
		var ball := _ball(one[0], Vector3(one[1], 0, 0))
		stage.add_child(ball)
		GameToon.dress(ball)
		balls.append(ball)
	var eye := Camera3D.new()
	game.add_child(eye)
	eye.fov = 30.0
	eye.make_current()
	var middle := stage.position + Vector3(0.45, 0.95, 0)
	eye.look_at_from_position(middle + Vector3(0, 0.45, 5.6), middle)
	GameCamera.yaw = 0.0
	RenderingServer.render_loop_enabled = false
	for i in 30:
		await physics_frame
	var many := int(said.turn)
	for i in many:
		who.rotation.y = -PI / 2.0 + TAU * i / many        # the models look along +X: first at us
		for ball in balls:
			ball.rotation.y = TAU * i / many
		await _shot(str(i))
	who.rotation.y = -PI / 2.0 + 0.35
	var face := stage.position + Vector3(0.0, 1.46, 0)
	eye.look_at_from_position(face + Vector3(0, 0.03, 1.15), face)
	await _shot("face")
	eye.fov = 48.0
	eye.look_at_from_position(middle + Vector3(0, 3.7, 7.3), middle)
	await _shot("far")
	quit()
