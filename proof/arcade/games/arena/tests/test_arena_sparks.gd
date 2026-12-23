extends TestKit
## The light of a blow must not hide the fighters. Counts real pixels with tools/measure_hits.gd in a second program that draws
## (needs xvfb-run); a machine without it only gets the first part, which adds up the size of the sparks.

const MOST_COVER: float = 0.08        ## of a fighter
const MOST_LIGHT: float = 0.12       ## square metres of light in all; most of it lies outside the bodies
const MOST_FACE: float = 0.25         ## of a face
const LONGEST: int = 3                ## steps it may be more

func run() -> void:
	_sizes()
	_pixels()


## Square metres of light at each step after a blow. A fighter seen from the side has about 0.6.
func _sizes() -> void:
	for level in range(1, 5):
		for counter: bool in [false, true]:
			var fx := ArnFx.new()
			fx.hit(Vector3(0, 1.3, 0), Vector3.RIGHT, level, Color.ORANGE, counter, false)
			var too_much: int = 0
			var most: float = 0.0
			for i in 40:
				var area: float = 0.0
				for b in fx.bits:
					var k: float = b.age / b.life
					var size: float = lerpf(b.from, b.to, 1.0 - (1.0 - k) * (1.0 - k))
					# part of its square that a shape fills with light one can see
					area += size * size * 4.0 * b.long * {ArnFx.CORE: 0.55, ArnFx.SOFT: 0.10, ArnFx.THIN: 0.06, ArnFx.STAR: 0.35, ArnFx.RING: 0.20, ArnFx.STREAK: 0.22}.get(b.shape, 0.30) * minf(1.0, 2.0 * pow(1.0 - k, b.fade))
				most = maxf(most, area)
				too_much += int(area > MOST_LIGHT)
				fx.step(ArnFx.PAUSE_PACE if i < 10 else 1.0, 1.0)
			check(too_much <= LONGEST, "strength %d%s: %.3f square metres of light at most, too much for %d steps" % [level, " counter" if counter else "", most, too_much])
			fx.free()


func _pixels() -> void:
	var found: Array = []
	if OS.execute("sh", ["-c", "command -v xvfb-run"], found) != 0:
		print("NOT CHECKED: no xvfb-run here, so no pixels were counted")
		check(OS.get_environment("GITHUB_ACTIONS") == "", "the build machine must have xvfb-run, or nobody counts the pixels")
		return
	var file: String = ProjectSettings.globalize_path("user://arena_hits_%d.json" % OS.get_process_id())
	OS.execute("xvfb-run", ["-a", OS.get_executable_path(), "--path", ProjectSettings.globalize_path("res://"), "--rendering-driver", "opengl3", "--audio-driver", "Dummy", "--resolution", "480x270",
		"-s", "games/arena/tools/measure_hits.gd", "--", file])
	var all: Variant = JSON.parse_string(FileAccess.get_file_as_string(file)) if FileAccess.file_exists(file) else null
	DirAccess.remove_absolute(file)
	check(all is Array and all.size() >= 7, "the second program has drawn its fights and counted")
	if not all is Array:
		return
	var red: Dictionary = {"hit": -1.0, "counter": 1.0}       # how much more red than green
	var blue: Dictionary = {"hit": 0.0, "block": 1.0}
	for r: Dictionary in all:
		var kind: String = (r["case"] as String).get_slice(" ", 3)
		check(r.landed == kind, "%s: lands as it should" % r["case"])
		var run_cover: int = _longest(r.cover, MOST_COVER)
		var run_face: int = _longest(r.face, MOST_FACE)
		check(r.cover.max() > 0.005, "%s: the blow can be seen (%.1f %% of a fighter)" % [r["case"], r.cover.max() * 100.0])
		check(run_cover <= LONGEST, "%s: at most %.1f %% of a fighter covered, above %.0f %% for %d steps" % [r["case"], r.cover.max() * 100.0, MOST_COVER * 100.0, run_cover])
		check(run_face <= LONGEST, "%s: at most %.0f %% of a face covered, above %.0f %% for %d steps" % [r["case"], r.face.max() * 100.0, MOST_FACE * 100.0, run_face])
		var redder: float = r.red - (1.0 - r.red - r.blue)
		match kind:
			"hit":
				red.hit = maxf(red.hit, redder)
				blue.hit = maxf(blue.hit, r.blue)
			"counter": red.counter = minf(red.counter, redder)
			"block": blue.block = minf(blue.block, r.blue)
	check(red.counter > red.hit + 0.03, "the light of a counter hit is red, that of others orange: red over green %+.2f, others %+.2f" % [red.counter, red.hit])
	check(blue.block > blue.hit + 0.05, "the light of a guard is bluer: %.2f of it, %.2f in hits" % [blue.block, blue.hit])


static func _longest(values: Array, limit: float) -> int:
	var most: int = 0
	var now: int = 0
	for v: float in values:
		now = now + 1 if v > limit else 0
		most = maxi(most, now)
	return most
