class_name WarGame
extends Node
## Hollow Tor: puts world, hero, foes, things and screens together and gives everyone his step, always in the same order.

enum Mode { LOADING, TITLE, PLAY, TALK, PAUSE, DEAD, ENDING }

const DEAD_STEPS: int = 170
const FALL_HURT: int = 12

var mode: Mode = Mode.LOADING
var save: WarSave
var inp := WarInput.new()
var world: WarWorld
var stage := Node3D.new()            ## everything that belongs to one run and is made anew
var hero: WarHero
var fight := WarFight.new()
var shots: WarShots
var things: WarThings
var fx: WarFx
var camera: WarCamera
var hud: WarHud
var menu: WarMenu
var talk := WarTalk.new()
var boss: WarBoss
var boss_on: bool = false
var fallen: Array[WarRagdoll] = []
var near: WarThings.Thing
var place: String = ""
var t: int = 0                       ## steps in this mode
var rest_left: int = 0
var rest_at: WarThings.Thing
var light: OmniLight3D               ## the beacon, dark until the end
var lantern := OmniLight3D.new()     ## goes with her where the sun does not reach: people must stand out from stone
var wall: StaticBody3D               ## mist that closes the arena during the last fight
var ending: String = ""
var ready_ms: int = 0
var point: Vector2 = Vector2.ZERO      ## where the mouse was last seen, or a finger: the system does not count that as the mouse
var _flick: float = 0.0
var _hints: Array = []


func _ready() -> void:
	TchPad.use("off")                      # nothing to press while the boat comes in
	process_mode = Node.PROCESS_MODE_ALWAYS
	var from: int = Time.get_ticks_msec()
	WarInput.add_actions()
	WarClips.install()
	WarSounds.install()
	save = WarSave.read()
	ActStep.reset()
	menu = WarMenu.new()
	menu.game = self
	hud = WarHud.new()
	hud.game = self
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	world = WarWorld.new()
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	world.progress.connect(func(share: float, _what: String) -> void: hud.loaded = share * 0.8)
	add_child(world)
	await world.build()
	add_child(stage)
	stage.process_mode = Node.PROCESS_MODE_PAUSABLE
	fx = WarFx.new()
	world.add_child(fx)
	camera = WarCamera.new()
	world.add_child(camera)
	_beacon()
	WarQuality.apply(self)
	hud.loaded = 0.85
	await get_tree().process_frame
	RigClips.warm()
	WarRun.build(self)
	hud.loaded = 0.92
	await WarWarm.run(self)
	hud.loaded = 1.0
	ready_ms = Time.get_ticks_msec() - from
	go_title()


func _exit_tree() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	SndBox.stop_music(0.3)
	ActStep.reset()
	var view: Viewport = get_viewport()
	view.scaling_3d_scale = 1.0
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	view.msaa_3d = Viewport.MSAA_DISABLED


func _beacon() -> void:
	light = world.lamp(WarIsle.ARENA + Vector3(0, 11.0, -20.5), Color(1.0, 0.74, 0.38), 60.0, 3.0)
	light.distance_fade_enabled = false
	light.visible = false
	var b := WarBuild.new(null, 5)
	b.glow = 2.6
	for i in 7:
		var a: float = TAU * i / 7.0
		b.turned(Vector3(cos(a) * 0.55, -0.9, sin(a) * 0.55), [[0, 0.42], [0.7, 0.34], [1.7 + 0.5 * (i % 3), 0.0]], 5, Color(1.0, 0.50 + 0.08 * (i % 3), 0.14, 0.0), false, Vector3(cos(a), 0, sin(a)) * -0.35)
	light.add_child(WarArms._node(b))
	for side: float in [0.0, PI]:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.5
		cone.bottom_radius = 7.0
		cone.height = 70.0
		cone.radial_segments = 20
		cone.rings = 1
		cone.cap_top = false
		cone.cap_bottom = false
		var beam := MeshInstance3D.new()
		beam.mesh = cone
		beam.material_override = air_mat(Color(1.0, 0.80, 0.46, 0.55), 0.0)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.transform = Transform3D(Basis(Vector3.UP, side) * Basis(Vector3.RIGHT, PI * 0.5 + 0.03), Vector3.ZERO).translated_local(Vector3(0, -35.0, 0))
		light.add_child(beam)
	lantern.omni_range = 7.5
	lantern.light_color = Color(1.0, 0.80, 0.56)
	world.add_child(lantern)
	wall = StaticBody3D.new()
	wall.collision_layer = 0
	wall.collision_mask = 0
	var s := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = Vector3(14, 8, 0.6)
	s.shape = f
	wall.add_child(s)
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(12, 5)
	m.mesh = q
	m.material_override = air_mat(Color(0.62, 0.78, 1.0, 0.8), 1.0)
	wall.add_child(m)
	wall.visible = false
	world.add_child(wall)
	wall.position = Vector3(0, 32.0, -143.8)


static func air_mat(color: Color, swirl: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://games/warden/shaders/war_beam.gdshader")
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("swirl", swirl)
	return m


# ---------------------------------------------------------------- modes

func set_mode(m: Mode) -> void:
	mode = m
	t = 0
	inp.on = m == Mode.PLAY
	inp.forget()
	get_tree().paused = m == Mode.PAUSE
	inp.pad = inp.pad or TchPad.on()       # hints name the buttons under the thumbs
	TchPad.use("play" if m in [Mode.PLAY, Mode.DEAD] else "menu")
	if DisplayServer.get_name() != "headless" and not TchPad.on():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if m in [Mode.PLAY, Mode.TALK, Mode.DEAD] else Input.MOUSE_MODE_VISIBLE


func go_title() -> void:
	set_mode(Mode.TITLE)
	world.mood.jump_to("shore")
	menu.open("title")
	SndBox.music("war_shore", 1.5)


## From the title into the world.
func play(anew: bool) -> void:
	menu.close()
	if anew:
		save.new_run()
		save.store()
	WarRun.build(self)
	set_mode(Mode.PLAY)
	hud.dark = 1.0
	hud.place_shown = ""
	_music()


func pause() -> void:
	set_mode(Mode.PAUSE)
	menu.open("pause")
	SndBox.play("menu", null, 0.0)


func resume() -> void:
	menu.close()
	set_mode(Mode.PLAY)


func back_to_hearth() -> void:
	WarRun.build(self)
	set_mode(Mode.PLAY)
	hud.dark = 1.0


func leave() -> void:
	save.store()
	get_tree().paused = false
	get_tree().change_scene_to_file(Launcher.MAIN)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouse and e.device != TchPad.SWIPE:
		point = e.position
	if e is InputEventMouseMotion and mode == Mode.PLAY:
		camera.feed(e.relative)
		_flick += e.relative.x
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4):
		inp.pad = true
	elif e is InputEventKey or e is InputEventMouseButton:
		inp.pad = false


func _physics_process(_delta: float) -> void:
	t += 1
	match mode:
		Mode.LOADING: return
		Mode.TITLE:
			menu.step()
			if is_inside_tree():               # not when the last line was chosen: back to the arcade
				_title_view()
		Mode.PAUSE:
			menu.step()
			if Input.is_action_just_pressed("war_pause") and t > 2 and mode == Mode.PAUSE:
				resume()
		Mode.PLAY: _play()
		Mode.TALK:
			hero.step(inp, camera.yaw)
			if is_instance_valid(boss) and boss.st in ["talk", "beaten"]:
				boss.step()
			_world_step(false)
			talk.step(self)
		Mode.DEAD:
			_world_step(true)
			hud.dark = clampf((t - 110) / 45.0, 0.0, 1.0)
			if t >= DEAD_STEPS:
				back_to_hearth()
		Mode.ENDING: WarEnding.step(self)


## The picture behind the title: Wren kneels in front of what lies before her.
func _title_view() -> void:
	var a: float = sin(t * 0.0021) * 0.5
	var eye := Vector3(0.6 + a * 1.6, 4.1, 20.2)
	if t == 1:
		hero.global_position = WarSpots.place(Vector3(2.9, WarSpots.G, 15.4))
		hero.yaw = deg_to_rad(8.0)
		for f: WarActor in fight.foes:
			f.visible = false
	camera.eye.global_transform = Transform3D(Basis.IDENTITY, eye).looking_at(Vector3(1.6 + a, 5.8, -16.0))
	camera.eye.fov = 58.0
	world.mood.step(eye, "shore")
	things.step()
	hero.show_pose("war_kneel", "loop", fmod(t / 110.0, 1.0))


# ---------------------------------------------------------------- playing

func _play() -> void:
	var runs: bool = ActStep.running()
	inp.step(not runs)
	if Input.is_action_just_pressed("war_pause") and t > 2:
		pause()
		return
	save.steps += 1
	if rest_left > 0:
		_rest()
	if runs:
		_use()
		_choose_lock()
	_world_step(runs)
	if mode == Mode.PLAY:
		_look_around()


## One step for everyone. In a freeze only sparks, camera and air go on.
func _world_step(runs: bool) -> void:
	if runs:
		fight.step()
		hero.step(inp, camera.yaw)
		fight.hot = false
		for f: WarActor in fight.foes.duplicate():
			(f as WarFoe).step()
			fight.hot = fight.hot or (f as WarFoe).fights()
		shots.step()
		if hero.st == "attack" and WarActor.phase_of(hero.attack, hero.t)[0] == "active":
			things.blade(hero.attack)
		_fallen_step()
	things.step()
	fx.step()
	camera.step(hero, inp.look())
	world.mood.step(camera.eye.global_position, WarIsle.place(hero.global_position))
	lantern.position = hero.global_position + Vector3(0.9, 2.3, 0.0) - hero.ahead() * 0.7
	lantern.light_energy = 2.3 * float(world.mood.now.lamp)
	lantern.visible = lantern.light_energy > 0.05
	WarLand.grass_material().set_shader_parameter("war_hero", hero.global_position)


func _fallen_step() -> void:
	for i in range(fallen.size() - 1, -1, -1):
		var r: WarRagdoll = fallen[i]
		r.step()
		if r.steps > 200:
			r.fade((r.steps - 200) / 60.0)
			if r.steps == 230:
				fx.burst("ember", r.middle(), Vector3.UP, 0.8)
			if r.steps >= 260:
				r.queue_free()
				fallen.remove_at(i)


func _use() -> void:
	near = things.near() if hero.st == "free" and rest_left == 0 else null
	if hero.st != "free" or rest_left > 0:
		return
	if hero.held != null:
		if inp.take("war_light"):
			hero.show_pose("throw_item", "active", 0.0)
			things.throw_it(false)
		elif inp.take("war_use"):
			things.throw_it(true)
		return
	if near == null or not inp.take("war_use"):
		return
	match near.kind:
		"key", "jar": things.pick_up(near)
		"lever":
			save.opened.append(near.id)
			things.open(near.id)
			save.store()
			SndBox.play("door", near.at)
		"hearth": rest(near)
		"person": _talk_to(near)
		"gate":
			if save.embers.size() >= 3:
				save.opened.append(near.id)
				things.open(near.id)
				save.store()
				fx.burst("ember", near.at + Vector3(0, 3.2, 0), Vector3.ZERO, 3.0)
			else:
				hud.say(WarText.t("gate_needs") % save.embers.size())


func rest(at: WarThings.Thing) -> void:
	rest_at = at
	rest_left = 130
	hero.lock = null
	hero.speed = Vector3.ZERO
	hero.enter("rest")
	hero.yaw = WarActor.yaw_to(hero.flat_to(at.at))
	if not at.id in save.lit:
		save.lit.append(at.id)
		things.set_hearth(at, true)
		fx.burst("ember", at.at + Vector3(0, 0.7, 0), Vector3.UP, 2.0)
		hud.banner(WarText.t("hearth_lit"), "")
		SndBox.play("war_fire", at.at)
	else:
		SndBox.play("heal")


func _rest() -> void:
	rest_left -= 1
	if rest_left == 65:
		save.hearth = rest_at.id
		WarRun.wake_foes(self)
		hero.rest_up()
		save.store()
	hud.dark = clampf(1.0 - absf(rest_left - 65) / 40.0, 0.0, 1.0)
	if rest_left == 0:
		hero.enter("free")


func _talk_to(p: WarThings.Thing) -> void:
	var key: String = WarTalk.next_line(p.id, save)
	hero.arm(false)                      # among friends the blade is put away
	hero.yaw = WarActor.yaw_to(hero.flat_to(p.at))
	start_talk(key, p.at + Vector3(0, 1.4, 0))


func start_talk(key: String, with: Vector3) -> void:
	if not key in save.told:
		save.told.append(key)
	hero.enter("talk")
	hero.speed = Vector3.ZERO
	talk.begin(key, with)
	camera.talk_with = with
	set_mode(Mode.TALK)


## Called when the last line is over.
func talk_done(key: String) -> void:
	camera.talk_with = Vector3.INF
	hero.arm(true)
	hero.enter("free")
	if key == "talk_end":
		WarEnding.begin(self)
		return
	set_mode(Mode.PLAY)
	if key == "talk_boss":
		start_boss()


func start_boss() -> void:
	WarRun.close_arena(self, true)
	boss.enter("ring")
	boss.rest = 50
	hero.lock = boss
	SndBox.music("war_boss", 0.8)


func _choose_lock() -> void:
	if inp.take("war_lock"):
		if hero.lock != null:
			hero.lock = null
		else:
			var way := Vector3(-sin(camera.yaw), 0, -cos(camera.yaw))
			hero.lock = fight.pick(hero.global_position, way, 17.0, 60.0)
			SndBox.play("menu", null, 0.0)
	if hero.lock == null:
		_flick = 0.0
		return
	if hero.lock.global_position.distance_to(hero.global_position) > 22.0:
		hero.lock = null
		return
	# a quick look to the side takes the next foe on that side
	_flick = _flick * 0.86 + inp.look().x * 26.0
	if absf(_flick) > 190.0:
		var side: float = signf(_flick)
		_flick = -side * 260.0
		var next: WarActor = null
		var least: float = INF
		for f: WarActor in fight.foes:
			if f == hero.lock or f.dead() or f.global_position.distance_to(hero.global_position) > 15.0:
				continue
			var off: float = -wrapf(WarActor.yaw_to(hero.flat_to(f.global_position)) - camera.yaw, -PI, PI) * side
			if off > 0.02 and off < least and off < 1.4:
				least = off
				next = f
		if next != null:
			hero.lock = next


## Places, falls, hints, the arena.
func _look_around() -> void:
	var at: Vector3 = hero.global_position
	if WarIsle.lost(at) and hero.st != "climb":
		_fell()
	if hero.dead():
		if mode == Mode.PLAY:
			save.deaths += 1
			save.store()
			set_mode(Mode.DEAD)
			SndBox.stop_music(1.0)
		return
	var now: String = WarIsle.place(at)
	if at.distance_to(WarIsle.ARENA) < WarIsle.ARENA_R:
		now = "arena"
	if now != place or hud.place_shown == "":
		place = now
		hud.show_place(now)
		_music()
	if not boss_on and is_instance_valid(boss) and boss.st == "talk" and at.distance_to(WarIsle.ARENA) < 12.5:
		if "talk_boss" in save.told:
			start_boss()
		else:
			hero.yaw = WarActor.yaw_to(hero.flat_to(boss.global_position))
			start_talk("talk_boss", boss.global_position + Vector3(0, 1.6, 0))
	hud.hint = ""
	for h: Array in WarSpots.HINTS:
		var missing: String = h[4]
		if Vector2(at.x - h[0], at.z - h[1]).length() < h[2] and absf(at.y - WarSpots.place(Vector3(h[0], WarSpots.C if h[1] < -44.0 else WarSpots.G, h[1])).y) < 9.0:
			if missing == "" or not (missing in save.embers or missing in save.opened or missing in save.shards or missing in save.lit):
				hud.hint = WarText.keys(WarText.t(h[3]), inp)


func _fell() -> void:
	fx.burst("splash", hero.global_position + Vector3(0, 0.5, 0), Vector3.UP)
	SndBox.play("war_splash")
	if hero.held != null:
		things.throw_it(true)
	hero.lose(FALL_HURT, "sea")
	hero.speed = Vector3.ZERO
	hero.knock = Vector3.ZERO
	hero.global_position = hero.safe_spots[0] + Vector3(0, 0.1, 0)
	hud.dark = 1.0
	camera.jump_to(hero)


func _music() -> void:
	SndBox.music("war_boss" if boss_on else {"shore": "war_shore", "cave": "war_cave"}.get(place, "war_crown"), 2.0)


# ---------------------------------------------------------------- what happened

func _on_foe(what: String, at: Vector3, more: Dictionary, foe: WarFoe) -> void:
	if what == "fall":
		_foe_fell(foe, more.push)
	else:
		_on_did(what, at, more)


func _foe_fell(foe: WarFoe, push: Vector3) -> void:
	WarEcho.play(self, "fall", foe.global_position + Vector3(0, 1, 0), {})
	if foe == boss:
		WarRun.close_arena(self, false)
		shots.clear()
		ActStep.slow(70, 3)
		hero.lock = null
		SndBox.stop_music(1.5)
		foe.enter("beaten")
		start_talk("talk_end", foe.global_position + Vector3(0, 1.2, 0))
		return
	fight.foes.erase(foe)
	if (WarSpots.FOES[foe.get_meta("number")] as Array).size() > 4:
		save.fallen.append(foe.get_meta("number"))
		save.store()
	fallen.append(WarRagdoll.make(foe.body, push, stage))
	if hero.lock == foe:
		hero.lock = fight.pick(hero.global_position, hero.ahead(), 7.0, 180.0)
	foe.queue_free()


func _on_did(what: String, at: Vector3, more: Dictionary) -> void:
	match what:
		"found_ember", "found_shard":
			var ember: bool = what == "found_ember"
			(save.embers if ember else save.shards).append(more.id)
			WarRun.give_powers(self)
			hero.rest_up()
			save.store()
			hud.banner(WarText.t("ember_" + more.id if ember else "shard"), WarText.keys(WarText.t("ember_%s_text" % more.id), inp) if ember else WarText.t("shard_text") % save.shards.size())
		"open":
			if more.id != "" and more.id not in save.opened:
				save.opened.append(more.id)
				save.store()
	WarEcho.play(self, what, at, more)
