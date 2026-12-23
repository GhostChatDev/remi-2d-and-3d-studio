extends SceneTree
## Rules of the crowd, without a screen: godot --headless -s <this file>   (inside a game that has the light people)
## 100 people walk for two minutes. Nobody jumps, nobody stands in another one, no size flickers, no twins walk behind each other.
func _initialize() -> void:
	go.call_deferred()                                     # not before the tree stands, else the camera stays at the origin


func go() -> void:
	var c := CityCrowd.new()
	c.add_path([Vector3(8, 0, -40), Vector3(8, 0, -10), Vector3(30, 0, -10)])
	c.add_path([Vector3(-8, 0, -40), Vector3(-8, 0, -10), Vector3(-30, 0, -10)])
	c.fill(100, 5)
	root.add_child(c)
	c.set_process(false)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 60
	var bad: PackedStringArray = []
	var twins := 0
	for r in c._roads:
		for i in r.row.size():
			var a: CityCrowd.Person = r.row[i]
			var b: CityCrowd.Person = r.row[(i + 1) % r.row.size()]
			if a.id == b.id and a.node.get_meta("coat") == b.node.get_meta("coat"):
				twins += 1
	if twins > 0:
		bad.append("%d pairs of twins" % twins)
	var changes := 0
	var jumps := 0
	var close := 0
	var aside := 0.0                                       # the fastest step to the side, against the way the body looks
	var moved := 0.0
	var old: Array[Vector3] = []
	var sizes: Array[int] = []
	for k in 3600:
		cam.position = Vector3(sin(k * 0.002) * 6.0, 1.7, -20.0 + 15.0 * cos(k * 0.0011) + 0.05 * sin(k * 1.3))      # a head that shakes a little
		c.step(1.0 / 30.0, cam)
		for i in c.people.size():
			var p := c.people[i]
			if k > 0:
				var d := old[i].distance_to(p.node.position)
				moved += d
				var gone := p.node.position - old[i]
				if p.size == 0 and p.waits <= 0.0 and p.speed > 0.6 and i % 7 == 0:      # near ones only: far ones take double steps
					aside = maxf(aside, absf(gone.dot(p.node.basis.x.normalized())) * 30.0)
				if d > 0.4:
					jumps += 1
				if sizes[i] != p.size:
					changes += 1
				old[i] = p.node.position
				sizes[i] = p.size
			else:
				old.append(p.node.position)
				sizes.append(p.size)
		if k % 30 == 0:
			for r in c._roads:
				for i in r.row.size():
					if r.row[i].node.position.distance_to(r.row[(i + 1) % r.row.size()].node.position) < 0.35:
						close += 1
	print("CROWD twins %d, jumps %d, size changes a person a minute %.1f, too close %.2f%%, mean speed %.2f m/s, fastest sideways %.2f m/s" % [twins, jumps, changes / 200.0, close * 100.0 / 12000.0, moved / 12000.0, aside])
	if jumps > 0:
		bad.append("jumps")
	if changes / 200.0 > 12.0:
		bad.append("sizes flicker")
	if close * 100.0 / 12000.0 > 1.0:
		bad.append("people in each other")
	if aside > 0.3:
		bad.append("feet slide sideways")
	print("GOOD" if bad.is_empty() else "BAD: " + ", ".join(bad))
	quit(0 if bad.is_empty() else 1)
