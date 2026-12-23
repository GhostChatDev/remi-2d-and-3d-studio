extends SceneTree
## One body at every step: walks from 1 to 40 metres away from every person in small steps with a shaking head, and back again.
##   godot --headless --fixed-fps 60 -s <this file>              looks which bodies are switched on (inside a game that has the people)
##   godot --fixed-fps 60 -s <this file>  (with a screen)      also counts the triangles that were really drawn: a head without a body has a count of its own
## Says GOOD or BAD.
const FROM := 1.0
const TO := 40.0
const STEP := 0.05                  ## metres
var bad: PackedStringArray = []


func _initialize() -> void:
	go.call_deferred()


func drawn() -> int:
	return RenderingServer.viewport_get_render_info(root.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)


## Which bodies are switched on. The near one is two parts, and one alone counts as broken (-1).
func on(p: CityPerson) -> Array[int]:
	var out: Array[int] = []
	if p.head.visible != p.body.visible:
		out.append(-1)
	elif p.head.visible:
		out.append(0)
	for i in CityLight.SIZES.size():
		if (p.bones.get_node("Light" + CityLight.SIZES[i].capitalize()) as MeshInstance3D).visible:
			out.append(i + 1)
	return out


func go() -> void:
	var screen := DisplayServer.get_name() != "headless"
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 60
	cam.near = 0.05
	var home := CityLight.home()
	for plain: bool in [false, true]:
		CityLight.folder = home if not plain else "res://nobody_lives_here"      # plain: as if the light files were not there
		if plain and not screen:
			continue
		for machine: String in (["light", "middle", "high"] if not plain else ["middle"]):
			CityLight.machine = machine
			for who: String in CityPerson.all():
				if machine != "light" and not plain and who != "nadia":
					continue
				var whole := {}                                   # triangles of every whole body
				var p := CityPerson.make(who)
				root.add_child(p)
				p.blinks = false
				p.move("walk")
				if CityLight.has(who) == plain:
					bad.append("%s: light bodies %s" % [who, "though there are none" if plain else "missing"])
				if screen:
					for k in 4:
						if plain and k > 1:
							break
						if plain:
							p.head.visible = k == 0
							p.body.visible = k == 0
							p.far.visible = k == 1
							cam.look_at_from_position(Vector3(0, 1.6, 4.0 if k == 0 else 20.0), Vector3(0, 1, 0))
						else:
							p.free()
							p = CityPerson.make(who, (["near"] + Array(CityLight.SIZES))[k])
							root.add_child(p)
							cam.look_at_from_position(Vector3(0, 1.6, 4), Vector3(0, 1, 0))
						for i in 4:
							await process_frame
						whole[drawn()] = k
					p.free()
					p = CityPerson.make(who)
					root.add_child(p)
					p.move("walk")
				var log_ := ""
				var last := -9
				var wrong := 0
				var steps := 0
				for way in 2:
					for k in int((TO - FROM) / STEP) + 1:
						var d := FROM + k * STEP
						d = d if way == 0 else FROM + TO - d
						cam.look_at_from_position(Vector3(0.02 * sin(k * 1.7), 1.6 + 0.02 * sin(k * 2.3), d + 0.03 * sin(k * 2.1)), Vector3(0, 0.95, 0))
						await process_frame
						steps += 1
						var now := 0
						if not plain:
							var o := on(p)
							now = o[0] if o.size() == 1 else -1
							if now < 0:
								wrong += 1
						if screen:
							await process_frame                   # what is drawn is known one frame later
							var n := drawn()
							if not whole.has(n):
								wrong += 1
								if wrong < 4:
									bad.append("%s at %.2f m draws %d triangles, not one of %s" % [who, d, n, whole.keys()])
							elif plain:
								now = whole[n]
							elif whole[n] != now:
								wrong += 1
						if now != last:
							log_ += "  %.2f m %s" % [d, "BROKEN" if now < 0 else ("far" if plain and now == 1 else (["near"] + Array(CityLight.SIZES))[now])]
							last = now
				print("%-6s %-6s %d steps, %d wrong %s" % ["plain" if plain else machine, who, steps, wrong, log_])
				if wrong > 0:
					bad.append("%s %s: %d steps wrong" % [machine, who, wrong])
				p.free()
	CityLight.folder = home
	for size: String in ["near"] + Array(CityLight.SIZES):                # asked for one size: this one at every distance
		var p := CityPerson.make("nadia", size)
		root.add_child(p)
		for k in 40:
			cam.look_at_from_position(Vector3(0, 1.6, 1.0 + k), Vector3(0, 0.95, 0))
			await process_frame
			await process_frame
			if on(p) != Array([(["near"] + Array(CityLight.SIZES)).find(size)], TYPE_INT, "", null):
				bad.append("asked for %s, got %s at %d m" % [size, on(p), k + 1])
				break
		p.free()
	print("GOOD" if bad.is_empty() else "BAD: " + ", ".join(bad))
	quit(0 if bad.is_empty() else 1)
