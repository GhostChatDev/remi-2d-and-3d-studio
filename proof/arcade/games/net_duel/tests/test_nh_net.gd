extends TestKit
## The haul with three real programs over UDP: two carry, a third comes in the middle and must see the same world at the same
## time. His voice reaches those near him and nobody else. Then one leaves, and at last the host.

const PORT: int = 47931

var ids: Array[int] = []
var files: Array[String] = []


func run() -> void:
	_begin("host")
	_wait(700)
	_begin("carry")
	_wait(8000)
	_begin("late")
	var began := Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 42000 and ids.any(func(id: int) -> bool: return OS.is_process_running(id)):
		OS.delay_msec(50)
	for id in ids:
		if OS.is_process_running(id):
			OS.kill(id)
	var seen: Array = files.map(func(f: String) -> Variant: return JSON.parse_string(FileAccess.get_file_as_string(f)))
	check(seen.all(func(s: Variant) -> bool: return s is Dictionary), "all three programs wrote down what they saw")
	if not seen.all(func(s: Variant) -> bool: return s is Dictionary):
		return
	var host: Dictionary = seen[0]
	var carry: Dictionary = seen[1]
	var late: Dictionary = seen[2]
	check(late.first.get("clock", 0) > 300 and late.first.mark >= 1 and late.first.people.size() == 3, "the late one comes in at %d steps and sees at once three people and checkpoint %d" % [late.first.get("clock", 0), late.first.get("mark", -1)])
	for s: Dictionary in [carry, late]:
		var worst: float = 0.0
		var shown: float = 0.0
		var n: int = 0
		for t: String in s.track:
			if host.track.has(t) and int(t) > int(s.first.clock) + 30:
				var a: Array = s.track[t]
				var b: Array = host.track[t]
				n += 1
				worst = maxf(worst, Vector3(a[0], a[1], a[2]).distance_to(Vector3(b[0], b[1], b[2])))
				shown += Vector3(a[3], a[4], a[5]).distance_to(Vector3(b[3], b[4], b[5]))
		print("HAUL NET: %d common moments, told load at most %.3f m apart, shown load %.2f m on average, own body off by %.3f m on average, at most %.2f m" % [n, worst, shown / maxi(n, 1), s.fix, s.worst_fix])
		check(n > 60 and worst < 0.02, "the load is told to be at the same place at the same time (%.3f m)" % worst)
		check(shown / maxi(n, 1) < 0.4, "and is shown close to it (%.2f m)" % (shown / maxi(n, 1)))
		check(s.end.get("phase", -1) == NhGame.Phase.WON and s.end.care == host.end.care and s.end.mark == host.end.mark and s.end.clock == host.end.clock, "the same end: %s" % [s.end])
		check(_same_people(s.end.get("people", []), host.end.get("people", [])), "the same people at the same places")
	check(host.near > 40 and carry.near > 40, "his voice is heard near him (%d and %d packets)" % [host.near, carry.near])
	check(host.far == 0 and carry.far == 0 and host.far_steps > 60 and carry.far_steps > 60, "and not from afar (%d and %d in %d and %d steps)" % [host.far, carry.far, host.far_steps, carry.far_steps])
	check(host.after.size() == 2 and late.after.size() == 2, "who leaves is gone for all")
	check(late.trouble.contains("gone"), "when the host leaves it is said: %s" % late.trouble)
	# the average, not the worst: when this machine is busy one program may stand still for a moment, and then a jump is right
	check(carry.fix < 0.2, "the own guess is close to what the host says (%.3f m)" % carry.fix)


func _begin(part: String) -> void:
	files.append(ProjectSettings.globalize_path("user://nh_%s.json" % part))
	DirAccess.remove_absolute(files[-1])
	ids.append(OS.create_process(OS.get_executable_path(), ["--headless", "--audio-driver", "Dummy", "--path", ProjectSettings.globalize_path("res://"), "-s", "games/net_duel/tests/nh_peer.gd", "--", part, str(PORT), files[-1]]))


func _wait(ms: int) -> void:
	OS.delay_msec(ms)


## "W1 host hold -1 at 1.0 2.0 3.0": the words must be equal, the places nearly.
func _same_people(a: Array, b: Array) -> bool:
	if a.size() != b.size() or a.size() != 3:
		return false
	for i in a.size():
		var x: PackedStringArray = str(a[i]).split(" at ")
		var y: PackedStringArray = str(b[i]).split(" at ")
		var p := x[1].split_floats(" ")
		var q := y[1].split_floats(" ")
		if x[0] != y[0] or Vector3(p[0], p[1], p[2]).distance_to(Vector3(q[0], q[1], q[2])) > 0.35:
			print("NOT THE SAME: %s / %s" % [a[i], b[i]])
			return false
	return true
