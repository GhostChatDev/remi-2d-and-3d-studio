extends TestKit
## The parts of Lantern Row: art, commands as signs, buttons that can be changed, what is saved, stages, practice.


func run() -> void:
	_falls()
	_jumps()
	StrSave.place = "user://street_test_parts.json"
	_art()
	_signs()
	_pad()
	_saved()
	_stages()
	_people()
	_words()
	_story()
	await _practice()


func _art() -> void:
	for id in StrRoster.IDS:
		var sheet := StrArt.sheet(id)
		var frames_here := 0
		for clip: String in sheet.clips:
			for phase: String in sheet.clips[clip]:
				frames_here += sheet.count(clip, phase)
		check(sheet.problems.is_empty() and frames_here >= 200, "%s has %d frames" % [id, frames_here])
		var missing: Array[String] = []
		for m in StrRoster.data(id).moves:
			for phase: String in ["startup", "active", "recovery"]:
				if not sheet.has(m.clip, phase):
					missing.append(m.clip + " " + phase)
		check(missing.is_empty(), "%s: every move has its pictures %s" % [id, missing])
		var differ := 0
		var own := StrArt.colors(id, 0)
		var second := StrArt.colors(id, 1)
		for i in own.size():
			differ += 1 if not own[i].is_equal_approx(second[i]) else 0
		check(own.size() <= SprPalette.MOST and second.size() == own.size() and differ >= 5, "%s: the second costume changes %d of %d colours" % [id, differ, own.size()])
		for mood: String in ["calm", "fierce"]:
			var eyes := StrArt.eyes(id, mood)
			check(StrArt.portrait(id, mood).get_image().get_pixelv(eyes).a > 0.5, "%s: the %s face is where the small windows look" % [id, mood])


func _signs() -> void:
	check(StrUi.signs("236+LP") == [["dir", 2], ["dir", 3], ["dir", 6], ["btn", "LP"]], "236+LP")
	check(StrUi.signs("[4]6+RP") == [["hold", 4], ["dir", 6], ["btn", "RP"]], "a charge is shown as held")
	check(StrUi.signs("LP+LK") == [["btn", "LP"], ["btn", "LK"]], "two buttons")
	for id in StrRoster.IDS:
		for m in StrRoster.data(id).moves:
			if StrUi.signs(m.cmd).is_empty():
				check(false, "%s %s has no command to show" % [id, m.id])
	var right := StrUi.arrow(3).get_image()
	check(right.get_pixel(7, 7) == Color.WHITE and right.get_pixel(7, 1) != Color.WHITE, "3 points down and to the right")
	var up_left := StrUi.arrow(7).get_image()
	check(up_left.get_pixel(1, 1) == Color.WHITE and up_left.get_pixel(1, 7) != Color.WHITE, "7 points up and to the left")


func _pad() -> void:
	var pad := StrPad.new()
	pad.reset(0)
	pad.reset(1)
	pad.change(0, "lp", KEY_K, -1)
	check(pad.binding(0, "lp")[0] == KEY_K and pad.binding(0, "hk")[0] == KEY_U, "a key that was taken changes places with the old one")
	pad.change(0, "lp", KEY_UP, -1)
	check(pad.binding(1, "up")[0] == KEY_K, "also when the other player had it")
	pad.reset(0)
	pad.reset(1)
	check(pad.binding(0, "lp")[0] == KEY_U and pad.binding(1, "up")[0] == KEY_UP, "as it was at first")
	pad.waiting = [1, "super"]
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F5
	key.pressed = true
	pad.catch_event(key)
	check(pad.waiting.is_empty() and pad.binding(1, "super")[0] == KEY_F5, "the next key is taken")
	var again := StrPad.new(JSON.parse_string(JSON.stringify(pad.to_save())))
	check(again.binding(1, "super")[0] == KEY_F5 and again.binding(1, "super")[1] == StrPad.PAD.super, "and survives the file")
	again.reset(1)
	Input.action_press("str_p1_throw")
	check(again.held(0) == FightInput.LP | FightInput.LK, "the throw button is light punch and light kick")
	Input.action_release("str_p1_throw")


func _saved() -> void:
	var path := "user://street_test_parts.json"
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{\"music\": \"loud\", \"level\": 99, \"pads\": [1, 2], \"best\": {\"juno\": 5000}}")
	file.close()
	var s := StrSave.new()
	check(s.data.music == 0.8 and s.data.level == 5 and s.data.pads == [{}, {}], "a broken file does no harm")
	check(not s.finished("juno", 6000, 2) and s.finished("juno", 4000, 3) and s.finished("bram", 9000, 1), "only a faster run is a best one")
	check(int(StrSave.new().data.best.juno) == 4000 and int(StrSave.new().data.cleared.juno) == 3, "kept in the file")
	check(StrSave.clock(3600 + 90) == "1:01.50", "a clock: %s" % StrSave.clock(3690))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _stages() -> void:
	near(StrStage.row_factor(StrStage.FEET), 1.0, 0.001, "the floor under the feet moves with the fighters")
	check(StrStage.row_factor(StrStage.FLOOR_TOP) < 0.75 and StrStage.row_factor(269) > 1.1, "far rows slide slower, near rows faster")
	for id in StrStage.ids():
		var last := 0.0
		var ok := true
		for i in StrStage.PAINTERS[id].LAYERS.size():
			var entry: Array = StrStage.PAINTERS[id].LAYERS[i]
			ok = ok and entry[1] > last and ResourceLoader.exists(StrStage.file(id, i))
			last = entry[1]
			var wide: int = (load(StrStage.file(id, i)) as Texture2D).get_width()
			ok = ok and wide >= 480 + 2 * StrStage.RANGE * float(entry[1])
		check(ok, "%s: layers from far to near, wide enough for every place of the camera" % id)


## The people who look on are smaller than the fighters and duller than any of them, on every stage.
func _people() -> void:
	var fighters := 9.0
	for id in StrRoster.IDS:
		fighters = minf(fighters, _loud(StrArt.sheet(id)))
	var small := StrArt.sheet("juno").region("guard_idle", "loop", 0.0).size.y * 0.8
	for stage in StrStage.ids():
		var source: String = (StrStage.PAINTERS[stage] as GDScript).source_code
		var most := 0.0
		var high := 0.0
		var here := {}
		for file in DirAccess.get_files_at("res://games/street/art/"):
			var who := file.trim_prefix("crowd_").trim_suffix(".json")
			if file.begins_with("crowd_") and file.ends_with(".json") and source.contains('"%s"' % who):
				var sheet := StrStage.people(who, stage)
				here[who] = true
				most = maxf(most, _loud(sheet))
				if who != "bruno_kaz":                          # a giant
					high = maxf(high, sheet.region("idle", "loop", 0.0).size.y)
		check(here.size() >= 5 and most < fighters * 0.6 and high <= small, "%s: %d onlookers, colours %.2f against %.2f of the fighters, at most %d px tall (%d allowed)" % [stage, here.size(), most, fighters, high, small])


## How loud a sheet is: how far its colours spread around their mean, 0..1.
func _loud(sheet: SprSheet) -> float:
	var image := sheet.texture.get_image()
	var all: Array[Color] = []
	var sum := Color(0, 0, 0)
	for y in range(0, mini(image.get_height(), 400), 3):
		for x in range(0, mini(image.get_width(), 500), 3):
			var c := image.get_pixel(x, y)
			if c.a > 0.5:
				all.append(c)
				sum += c
	sum /= all.size()
	var away := 0.0
	for c in all:
		away += Vector3(c.r - sum.r, c.g - sum.g, c.b - sum.b).length()
	return away / all.size()


## Sentences are written like sentences; only titles, labels and buttons stand in capitals.
func _words() -> void:
	var told: Array[String] = []
	var story := StrLadder.story()
	for id in StrRoster.IDS:
		told.append_array(story.intro[id])
		told.append_array(story.ending[id])
		for r: Dictionary in story.ladder[id]:
			for line: Array in r.say:
				told.append(line[1])
	for page: Array in StrHelp.PAGES:
		for row: Array in page[1]:
			told.append(row[1])
	told.append_array(StrMenu.MAIN_NOTES.values())
	for task in StrLessons.tasks():
		told.append(task.text)
	for id in StrRoster.IDS:
		for trial: Dictionary in StrTrials.of(id):
			told.append(trial.tip)
	var loud := RegEx.create_from_string("[A-Z]{2,}[ ,.!?']+[A-Z]{2,}")
	var wrong := told.filter(func(t: String) -> bool: return loud.search(t) != null or not t.right(1) in [".", "!", "?", '"'])
	check(told.size() > 80 and wrong.is_empty(), "%d sentences in normal writing %s" % [told.size(), wrong])


func _story() -> void:
	for id in StrRoster.IDS:
		var rungs := StrLadder.rungs(id)
		var met := {}
		for r: Dictionary in rungs:
			met[r.rival] = true
			for line: Array in r.say:
				if SprFont.wrap(line[1], 404).count("\n") > 2:
					check(false, "too long: %s" % line[1])
		check(rungs.size() == 4 and met.size() == 4 and rungs[3].get("shadow", false), "%s meets all, at the end the own shadow" % id)
		check(StrLadder.story().intro[id].size() == 3 and StrLadder.story().ending[id].size() == 3, "%s has a beginning and an end" % id)
		for text: String in StrLadder.story().intro[id] + StrLadder.story().ending[id]:
			if SprFont.wrap(text, 404).count("\n") > 2:
				check(false, "too long: %s" % text)


## The training room measures what the data promises, and reads motions as they are drawn.
func _practice() -> void:
	var m := StrMatch.make({"ids": ["juno", "suna"], "stage": "market", "practice": true})
	root.add_child(m)
	await frames(2)
	for guard in 2:
		m.practice.reset()
		m.practice.does = 3 if guard else 0
		m.sim.fighters[0].x = -350
		m.sim.fighters[1].x = 350
		_run(m, FightInput.LP, 2)
		_run(m, 0, 60)
		var data := StrRoster.data("juno").get_move("light_punch")
		check(m.practice.advantage == (data.adv_block if guard else data.adv_hit), "measured on %s: %s" % ["guard" if guard else "hit", m.practice.advantage])
	check(m.sim.fighters[1].hp == m.sim.fighters[1].data.hp, "health comes back")
	_run(m, FightInput.DOWN, 3)
	_run(m, FightInput.DOWN | FightInput.RIGHT, 3)
	_run(m, FightInput.RIGHT, 2)
	_run(m, FightInput.RIGHT | FightInput.LP, 3)
	var read := ""
	for h in m.practice.history:
		read += h.motion
	check(read == "236", "the quarter circle was read as %s" % read)
	check([m.practice.history[3].dir, m.practice.history[2].dir, m.practice.history[1].dir] == [2, 3, 6], "the history shows down, down-right, right")
	_run(m, 0, 80)
	m.practice.does = 1
	_run(m, 0, 5)
	check(m.sim.fighters[1].state == FightBody.State.CROUCH, "the dummy crouches")
	m.practice.does = 2
	_run(m, 0, 20)
	check(m.sim.fighters[1].y > 0, "the dummy jumps")
	m.practice.does = 0
	_run(m, 0, 120)
	var before := m.sim.fighters[0].meter
	_run(m, FightInput.AUX2, 2)
	check(m.sim.flash > 0 and m.shown_flash > 0 and before == m.sim.rules.meter_max, "the super stops the world")
	_run(m, 0, 60)
	check(m.log.get("super", 0) == 1, "and happens once")
	m.queue_free()
	await frames(1)


func _run(m: StrMatch, bits: int, steps: int) -> void:
	for i in steps:
		m.step(bits, 0)


## A body that turns over in the air needs many pictures, or it jumps: they were once so few that nine tenths of it moved at a time.
func _falls() -> void:
	var few: Array[String] = []
	for id in StrRoster.IDS:
		var sheet := StrArt.sheet(id)
		for need: Array in [["thrown", 18], ["knockdown", 12], ["ko", 12], ["launched", 8]]:
			var n: int = sheet.clips[need[0]].stun.size()
			if n < need[1]:
				few.append("%s %s %d" % [id, need[0], n])
	check(few.is_empty(), "falls and throws have enough pictures %s" % [few])


## Between two frames that follow each other no more than this part of the body may move; it was once 1.37, then 1.02.
const JUMP: float = 0.72


func _jumps() -> void:
	for id in StrRoster.IDS:
		var sheet := StrArt.sheet(id)
		var image := sheet.texture.get_image()
		image.decompress() if image.is_compressed() else null
		image.convert(Image.FORMAT_RGBA8)
		var bytes := image.get_data()
		var most := 0.0
		var where := ""
		for clip: String in sheet.clips:
			var frames_of: Array = []
			for phase: String in ["loop", "startup", "active", "recovery", "stun"]:
				frames_of.append_array(sheet.clips[clip].get(phase, []))
			for i in range(1, frames_of.size()):
				var moved := _moved(bytes, image.get_width(), frames_of[i - 1], frames_of[i])
				if moved > most:
					most = moved
					where = "%s, picture %d of %d" % [clip, i + 1, frames_of.size()]
		check(most > 0.2 and most <= JUMP, "%s: at most %.2f of the body moves from one picture to the next (%s)" % [id, most, where])


## Counted in every second pixel of both ways.
func _moved(bytes: PackedByteArray, wide: int, a: Array, b: Array) -> float:
	var area := 0
	var other := 0
	for y in range(-maxi(a[5], b[5]), maxi(a[3] - a[5], b[3] - b[5]), 2):
		for x in range(-maxi(a[4], b[4]), maxi(a[2] - a[4], b[2] - b[4]), 2):
			var ax := x + int(a[4])
			var ay := y + int(a[5])
			var bx := x + int(b[4])
			var by := y + int(b[5])
			var in_a: bool = ax >= 0 and ay >= 0 and ax < a[2] and ay < a[3] and bytes[((int(a[1]) + ay) * wide + int(a[0]) + ax) * 4 + 3] != 0
			var in_b: bool = bx >= 0 and by >= 0 and bx < b[2] and by < b[3] and bytes[((int(b[1]) + by) * wide + int(b[0]) + bx) * 4 + 3] != 0
			area += int(in_a)
			other += int(in_a != in_b)
	return float(other) / maxi(area, 1)
