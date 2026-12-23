extends TestKit
## Who stands in a room is seen: over the ground, as high as a hero, the picture is at least two steps lighter than the dark line round him, and
## nowhere as bright as the edge the light gives him. Looked at on a real screen: like test_stg_screen.gd it starts itself again in a program that draws.

const MAP: Array = [
	"##############################", "####                      ####", "##                          ##", "#                            #", "#                            #", "#                            #", "#                            #",
	"#                            #", "#                            #", "#                            #", "#        ,'##',              #", "#      /########\\          ,'#", "#    ,'##########',      /####",
	"#P ,'##############\\   ,'#####", "##############################", "##############################", "##############################"]
const TALL: int = 56


func run() -> void:
	if DisplayServer.get_name() != "headless":
		await _rooms()
		return
	if OS.execute("sh", ["-c", "command -v xvfb-run"]) != 0:
		print("NOT CHECKED: no xvfb-run here, so nobody looked at a room")
		check(OS.get_environment("CI") == "", "the build machine must have xvfb-run")
		return
	var said := []
	OS.execute("xvfb-run", ["-a", OS.get_executable_path(), "--path", ProjectSettings.globalize_path("res://"), "--rendering-driver", "opengl3", "--audio-driver", "Dummy", "--resolution", "480x270", "-s", get_script().resource_path], said, true)
	print(said[0])
	check("RESULT: PASS" in said[0] and not "SCRIPT ERROR" in said[0] and not "FAIL:" in said[0], "the program that draws found all well")


func _rooms() -> void:
	StgGround.folder = "user://test_stand"
	var small := SubViewport.new()
	small.size = StgWords.PICTURE
	small.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	small.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	root.add_child(small)
	for name: String in StgWords.PLACES:
		for more: String in ["", ", two torches, a statue, columns, fog"]:
			var map := ActMap.make(MAP)
			var room := StgWords.room(StgWords.place("a " + name + more, {"map": map, "seed": 5}), map)
			small.add_child(room)
			small.add_child(map)
			room.at_camera(Rect2(Vector2.ZERO, small.size))
			await frames(3)
			await RenderingServer.frame_post_draw
			var is_ := _steps(small.get_texture().get_image(), map, room.ramps[0])
			check(is_.x <= 14 and is_.y <= 4, "a %s%s: %d %% of what is behind a hero is as dark as his line, %d %% as bright as his edge" % [name, more, is_.x, is_.y])
			room.free()
			map.free()
	for f in DirAccess.get_files_at(StgGround.folder):
		DirAccess.remove_absolute(StgGround.folder + "/" + f)


## Of the px over the ground, in hundredths: [darker than step 2, brighter than step 7].
func _steps(im: Image, map: ActMap, ramp: PackedColorArray) -> Vector2i:
	var dark := 0
	var bright := 0
	var all := 0
	var low := (ramp[1].get_luminance() + ramp[2].get_luminance()) * 0.5
	var high := (ramp[7].get_luminance() + ramp[8].get_luminance()) * 0.5
	for x in range(20, 460, 2):
		var ground := map.floor_at(x, 100)
		for y in range(ground - TALL, ground - 4, 2):
			var l := im.get_pixel(x, y).get_luminance()
			all += 1
			dark += int(l < low)
			bright += int(l > high)
	return Vector2i(100 * dark / all, 100 * bright / all)
