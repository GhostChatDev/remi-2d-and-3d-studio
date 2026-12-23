extends TestKit
## On a screen with 144 pictures a second a painted hero and the world glide, and his planted foot stands still; at 60 not one pixel changes.
## Looks at what is really drawn, in a second program (needs xvfb-run).


func run() -> void:
	if OS.execute("sh", ["-c", "command -v xvfb-run"]) != 0:
		print("NOT CHECKED: no xvfb-run here, so nothing was drawn")
		check(OS.get_environment("CI") == "", "the build machine must have xvfb-run, or nobody looks at the pictures")
		return
	var folder := ProjectSettings.globalize_path(PicPaper.make("user://paper/glide"))
	var before := glide(folder, 144, "today", 14)
	check(_uneven(before.camera) > 15.0, "without Even the world goes nothing and then %.0f px: this test can see it" % _uneven(before.camera))
	var g := glide(folder, 144, "even", 50)
	check(_uneven(g.camera) < 1.6, "the world goes the same way in every picture, give or take %.2f px" % _uneven(g.camera))
	check(_uneven(g.hero) < 7.0, "his head too, as far as he nods: %.2f px" % _uneven(g.hero))
	var most := 0.0
	var stood := 0
	for i in range(1, g.foot.size()):
		if g.high[i] > 467.0 and g.high[i - 1] > 467.0:
			stood += 1
			most = maxf(most, absf(g.foot[i] - g.foot[i - 1]))
	check(stood >= 8 and most < 1.0, "his planted foot moves at most %.2f px from picture to picture (%d pictures)" % [most, stood])
	check(glide(folder, 60, "even", 5).same == glide(folder, 60, "today", 5).same, "at 60 pictures a second they are the same byte for byte")


## What kit/pic/tests/pic_glide.gd has seen.
func glide(folder: String, rate: int, how: String, many: int) -> Dictionary:
	var said := []
	OS.execute("xvfb-run", ["-a", OS.get_executable_path(), "--rendering-driver", "opengl3", "--audio-driver", "Dummy", "--resolution", "64x64", "--fixed-fps", str(rate),
		"--path", ProjectSettings.globalize_path("res://"), "-s", "res://kit/pic/tests/pic_glide.gd", "--", folder, how, "many=%d" % many], said, true)
	for line: String in (said[0] as String).split("\n"):
		if line.begins_with("GLIDE "):
			return JSON.parse_string(line.trim_prefix("GLIDE "))
	check(false, "the second program has drawn: %s" % said[0])
	return {"camera": [], "hero": [], "foot": [], "high": [], "same": []}


## The greatest difference between the ways of two pictures that follow each other.
func _uneven(at: Array) -> float:
	var most := 0.0
	for i in range(2, at.size()):
		most = maxf(most, absf((at[i] - at[i - 1]) - (at[i - 1] - at[i - 2])))
	return most
