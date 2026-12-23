extends SceneTree
## A picture for whoever cannot hear: both tunes of real instruments over time. Above, all that sounds, low to high, with the theme drawn over
## it; below, how loud each layer is, so one sees the beginning, the rise and the turn. Writes tests/band.png. From the project folder:
##   xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy --resolution 1280x720 -s kit/sound/tests/band_bench.gd

const TUNES: Array[String] = ["stone_remembers", "loose_rivets"]
const RATE: int = 16000
const LEFT: float = 150.0
const WIDE: int = 1100
const HIGH: int = 176
const LOW: float = 50.0          # Hz at the lower edge
const TOP: float = 6400.0
const COLOURS: Array[Color] = [Color("e8b04a"), Color("5fb7c9"), Color("8ccf6b"), Color("e2725b"), Color("b18be0"), Color("9aa3ad")]


class Sheet extends Control:
	var tunes: Array[Dictionary] = []

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1280, 720), Color("14161b"))
		var font := ThemeDB.fallback_font
		for i in tunes.size():
			var t := tunes[i]
			var y := 8.0 + i * 358.0
			draw_string(font, Vector2(LEFT, y + 18), t.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("f2efe6"))
			draw_string(font, Vector2(LEFT + 260, y + 18), t.facts, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("9aa3ad"))
			draw_texture(t.picture, Vector2(LEFT, y + 28))
			for hz: float in [100.0, 1000.0, 4000.0]:
				var high := y + 28 + HIGH * (1.0 - log(hz / LOW) / log(TOP / LOW))
				draw_string(font, Vector2(LEFT - 62, high + 4), "%d Hz" % hz, HORIZONTAL_ALIGNMENT_RIGHT, 54, 12, Color("9aa3ad"))
				draw_line(Vector2(LEFT - 4, high), Vector2(LEFT, high), Color("9aa3ad"))
			for n: Dictionary in t.theme:
				var hz := 440.0 * pow(2.0, (n.midi - 69) / 12.0)
				var high := y + 28 + HIGH * (1.0 - log(hz / LOW) / log(TOP / LOW))
				draw_line(Vector2(LEFT + n.t * t.scale, high), Vector2(LEFT + (n.t + n.s) * t.scale - 1.0, high), Color("ffffff"), 2.5)
			var lane := y + 32 + HIGH
			for k: int in t.layers.size():
				var l: Dictionary = t.layers[k]
				var colour := COLOURS[k]
				var base := lane + (k + 1) * 23.0
				draw_string(font, Vector2(LEFT - 142, base - 4), "%s from heat %.2f" % [l.name, l.from], HORIZONTAL_ALIGNMENT_RIGHT, 134, 11, colour)
				for x in WIDE:
					var tall: float = clampf(1.0 + linear_to_db(maxf(l.loud[x], 0.0001)) / 36.0, 0.0, 1.0) * 22.0
					draw_line(Vector2(LEFT + x + 0.5, base), Vector2(LEFT + x + 0.5, base - tall), Color(colour, 0.85))
			for b in 5:
				var x: float = LEFT + b * WIDE / 4.0
				draw_line(Vector2(x, y + 26), Vector2(x, lane + 118), Color(1, 1, 1, 0.35))
				if b < 4:
					draw_string(font, Vector2(x + 5, lane + 130), t.parts[b], HORIZONTAL_ALIGNMENT_LEFT, 270, 12, Color("c9c4b8"))


func _initialize() -> void:
	var sheet := Sheet.new()
	sheet.size = Vector2(1280, 720)
	for id in TUNES:
		sheet.tunes.append(_tune(id))
	root.add_child(sheet)
	for i in 3:
		await process_frame
	print("written: tests/band.png ", error_string(root.get_texture().get_image().save_png("res://kit/sound/tests/band.png")))
	quit()


func _tune(id: String) -> Dictionary:
	var bank: SndBank = load(SndBank.BANDS + id + ".res")
	var song := SndSong.parse(FileAccess.get_file_as_string(SndBank.BANDS + id + ".txt"))
	var seconds: float = bank.about.length / 60.0
	var all := SndChip.silence(seconds, RATE)
	var layers: Array = []
	for l: Dictionary in bank.about.layers:
		var play: AudioStreamPlayback = (bank.sounds[l.name][0] as AudioStream).instantiate_playback()
		play.start(0.0)
		var mixed := play.mix_audio(AudioServer.get_mix_rate() / RATE, all.size())
		var loud: PackedFloat32Array = []
		loud.resize(WIDE)
		for i in all.size():
			var x := (mixed[i].x + mixed[i].y) * 0.5
			all[i] += x
			loud[mini(i * WIDE / all.size(), WIDE - 1)] += x * x * WIDE / all.size()
		var smooth: PackedFloat32Array = []
		for x in WIDE:
			var sum := 0.0
			for k in range(maxi(x - 4, 0), mini(x + 5, WIDE)):
				sum += loud[k] / 9.0
			smooth.append(sqrt(sum) / 0.19)
		layers.append({"name": l.name, "from": l.from, "loud": smooth})
	var theme: Array = []
	for w in song.band:
		if w[0] == "layer" and w[1] == "song":
			for channel in w.slice(2):
				if song.channels.has(channel) and channel != "vs":
					theme.append_array(song.notes(channel))
	var facts := "%d beats a minute, %.0f s, %.1f MB, loudness %.0f dB" % [song.bpm, seconds, FileAccess.get_file_as_bytes(SndBank.BANDS + id + ".res").size() / 1000000.0, linear_to_db(SndChip.loudness(all, RATE))]
	return {"title": song.title, "facts": facts, "picture": _picture(all), "theme": theme, "scale": WIDE / seconds, "layers": layers,
		"parts": ["1-8: one voice tells it", "9-16: the strings take the theme", "17-24: the turn, it climbs", "25-32: back, higher, and home"] if id == TUNES[0] else ["1-8: the riff", "9-16: the theme", "17-24: the turn, the floor drops", "25-32: a third higher, by two"]}


## Low to high over time; the ear hears the highs louder than they are, so they are drawn brighter.
func _picture(s: PackedFloat32Array) -> Texture2D:
	var image := Image.create(WIDE, HIGH, false, Image.FORMAT_RGB8)
	var size := 4096
	for x in WIDE:
		var from := clampi(int((x + 0.5) * s.size() / WIDE) - size / 2, 0, s.size() - size)
		var cut := s.slice(from, from + size)
		for i in size:
			cut[i] *= 0.5 - 0.5 * cos(TAU * i / size)
		var energy := SndChip.spectrum(cut, 12)
		for y in HIGH:
			var hz := LOW * pow(TOP / LOW, 1.0 - (y + 0.5) / HIGH)
			var at := hz * size / RATE
			var e := lerpf(energy[int(at)], energy[int(at) + 1], at - int(at))
			var k := clampf((10.0 * log(e + 1e-12) / log(10.0) + 6.0 * log(hz / 1000.0) / log(2.0) * 0.6 - 2.0) / 50.0, 0.0, 1.0)
			image.set_pixel(x, y, Color("14161b").lerp(Color("35507a"), minf(k * 1.8, 1.0)).lerp(Color("f0a35c"), clampf(k * 1.9 - 0.9, 0.0, 1.0)))
	return ImageTexture.create_from_image(image)
