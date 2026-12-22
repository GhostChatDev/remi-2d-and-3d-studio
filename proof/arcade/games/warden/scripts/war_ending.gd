class_name WarEnding
extends RefCounted
## The end: a choice, the beacon burns, the storm opens into a dawn, three lines, the numbers of the run.

const TURN: int = 170                ## steps for one picture


static func begin(g: WarGame) -> void:
	g.set_mode(WarGame.Mode.ENDING)
	g.ending = ""
	g.menu.open("choice")
	g.hud.dark = 0.0


static func choose(g: WarGame, stay: bool) -> void:
	g.ending = "end_stay" if stay else "end_go"
	g.t = 0
	g.menu.close()
	g.light.visible = true
	SndBox.play("war_fire")
	SndBox.play("level_up")
	SndBox.music("war_shore", 3.0)
	g.hud.new_best = g.save.finish()
	# the run is over: the next one starts on the beach
	g.hud.final = [WarSave.clock(g.save.steps), g.save.deaths, g.save.shards.size()]
	g.save.new_run()
	g.save.store()


## Which line of the end is shown (0..2), 3 = the numbers.
static func page(g: WarGame) -> int:
	return clampi((g.t - 60) / TURN, 0, 3)


static func step(g: WarGame) -> void:
	g.menu.step()
	g.things.step()
	g.fx.step()
	if g.ending == "":
		g.world.mood.step(g.camera.eye.global_position, "crown")
		return
	var a: float = 0.62 - g.t * 0.0005
	var c: Vector3 = WarIsle.ARENA + Vector3(0, 0, -20.5)
	var eye: Vector3 = c + Vector3(sin(a) * 25.0, 2.6 + minf(g.t, 900) * 0.004, cos(a) * 25.0)
	g.camera.eye.global_transform = Transform3D(Basis.IDENTITY, eye).looking_at(c + Vector3(1.0, 7.2, 0))
	g.camera.eye.fov = 56.0
	g.world.mood.step(eye, "dawn" if g.t > 60 + TURN else "crown")
	g.light.rotation.y = g.t * 0.012
	g.light.light_energy = 6.0 + sin(g.t * 0.05)
	if g.t % 5 == 0:
		g.fx.burst("ember", WarIsle.ARENA + Vector3(0, 10.6, -20.5), Vector3.UP, 0.12)
	if is_instance_valid(g.boss):
		g.boss.visible = false
	g.hero.global_position = WarIsle.ARENA + Vector3(6.2, 0.1, -9.0)
	g.hero.yaw = 0.35
	g.hero.show_pose("idle", "loop", fmod(g.t / 110.0, 1.0))
	if page(g) == 3 and g.t > 60 + TURN * 3 + 40 and Input.is_action_just_pressed("war_ok"):
		g.light.visible = false
		WarRun.build(g)
		g.go_title()
