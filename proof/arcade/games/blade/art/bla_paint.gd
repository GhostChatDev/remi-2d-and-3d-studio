class_name BlaPaint
extends RefCounted
## Small pictures from lines of text: the moth, the springer, darts, hearts, lamps. One letter is one pixel.

const KEY: Dictionary = {"k": Color("#1c1028"), "m": Color("#7a2f8c"), "p": Color("#d86ad8"), "w": Color("#ffe8ff"), "y": Color("#ffe07a"), "o": Color("#ff8a3c"), "g": Color("#3f8a3a"), "l": Color("#8ae05a"),
	"n": Color("#d8f8a0"), "r": Color("#e8485a"), "d": Color("#8c2438"), "s": Color("#5a6480"), "t": Color("#c8d4e4"), "b": Color("#3a4058"), "e": Color("#4a3a50")}
const MOTH: Array[Array] = [
	["....................", ".mm..............mm.", ".mppm..........mppm.", ".mpwpm.kk..kk.mpwpm.", ".mppwpmk.kk.kmpwppm.", "..mppppmkyykmppppm..", "..mpwpppkyykpppwpm..", "...mppppkyykppppm...", "....mmppkookppmm....", "...mpppmkookmpppm...", "...mpwpmkkkkmpwpm...", "....mpm..kk..mpm....", ".....m...kk...m....."],
	["....................", "....................", ".......kk..kk.......", "mmmm...k.kk.k...mmmm", "mpppmmm.kyyk.mmmpppm", ".mpwpppmkyykmpppwpm.", "..mmpppppkkpppppmm..", "....mmppkookppmm....", "...mpppmkookmpppm...", "..mppwpmkookmpwppm..", "..mpppm.kkkk.mpppm..", "...mmm...kk...mmm...", ".........kk........."]]
const SPRING: Dictionary = {
	"idle": ["......gggggg......", "....ggllllllgg....", "...gllnnllllllg...", "..glnnllllllllkg..", "..gllllkwllkwllg..", ".gllllkkwlkkwllg..", ".gglllllllllllgg..", "..gggkrrrrrrkgg...", "....ss.kkkk.ss....", "...ss........ss...", "..tss........sst..", "..kkkk......kkkk.."],
	"ready": ["..................", "..................", "..................", "......gggggg......", "...gggllllllggg...", "..glnnllllllllkg..", ".gllllkkwlkkwlllg.", ".gllllkkwlkkwlllg.", ".gggkrrrrrrrrkggg.", "...ssskkkkkksss...", "..tss........sst..", "..kkkk......kkkk.."],
	"go": [".....gggggg.......", "...ggllllllgg.....", "..gllnnllllllg....", "..glnllkwllkwg....", "..gllllkwllkwg....", "...gkrrrrrrkg.....", "....gkrrrrkg......", ".....gkkkkg.......", ".....ss..ss.......", "....ss....ss......", "...ss......ss.....", "..tt........tt...."]}
const HEART: Array[String] = [".rr..rr.", "rwwrrrrr", "rwrrrrrr", "rrrrrrrd", ".rrrrrd.", "..rrrd..", "...rd..."]
const LAMP: Array[String] = ["...ee...", "..e..e..", ".eeeeee.", ".eyyyye.", ".eywwye.", ".eywwye.", ".eyooye.", ".eyooye.", ".eeeeee.", "..eeee.."]
const DART: Array[String] = ["oo..yyy...", ".ooyyywww.", "oooyywwwww", ".ooyyywww.", "oo..yyy..."]
static var _sheets: Dictionary = {}
static var _pictures: Dictionary = {}


static func texture(name_: String) -> Texture2D:
	if not _pictures.has(name_):
		var lines: Array = {"heart": HEART, "lamp": LAMP, "dart": DART}[name_]
		_pictures[name_] = ImageTexture.create_from_image(SprPaint.outlined(SprPaint.image(PackedStringArray(lines), KEY), KEY.k))
	return _pictures[name_]


## The moth and the springer as sheets, so that they are drawn and cut like everyone.
static func sheet(name_: String) -> SprSheet:
	if _sheets.has(name_):
		return _sheets[name_]
	var frames: Dictionary = {"idle": MOTH, "ready": [MOTH[0]], "go": [MOTH[1]]} if name_ == "moth" else {"idle": [SPRING.idle], "ready": [SPRING.ready], "go": [SPRING.go]}
	var images: Array[Image] = []
	for clip: String in frames:
		for lines: Array in frames[clip]:
			images.append(SprPaint.outlined(SprPaint.image(PackedStringArray(lines), KEY), KEY.k))
	var packed := SprBake.pack(images, 256)
	var out := SprSheet.new()
	out.texture = ImageTexture.create_from_image(packed.image)
	var i := 0
	for clip: String in frames:
		var list: Array = []
		for lines: Array in frames[clip]:
			var r: Rect2i = packed.rects[i]
			list.append([r.position.x, r.position.y, r.size.x, r.size.y, r.size.x / 2, r.size.y - 1])
			i += 1
		if name_ == "moth" and clip == "idle":
			list = [list[0], list[1], list[0], list[1]]
		out.clips[clip] = {"loop": list}
	_sheets[name_] = out
	return out


static func shot(canvas: ActShots, s: Dictionary) -> void:
	var at: Vector2 = s.at.round()
	var way: Vector2 = s.v.normalized()
	var side := way.orthogonal()
	match s.clip:
		"dart":
			var t := texture("dart")
			canvas.draw_texture_rect(t, Rect2(at - t.get_size() * 0.5, Vector2(t.get_width() * (-1 if s.v.x < 0 else 1), t.get_height())), false)
		"lance":
			var tail := at - way * minf(26.0, s.age * 5.0)
			for part: Array in [[7.0, Color("#ff5a3c")], [4.0, Color("#ffe07a")], [2.0, Color.WHITE]]:
				canvas.draw_colored_polygon([tail, at + side * part[0], at + way * (part[0] + 3.0), at - side * part[0]], part[1])
		"crescent", "wave_blade":
			var mine: bool = s.team == ActBox.HERO
			var r: float = s.size * 0.62
			for part: Array in [[1.0, Color("#ff5a3c") if mine else Color("#c02848")], [0.62, Color.WHITE if mine else Color("#ffb850")]]:
				var points: PackedVector2Array = []
				for i in 9:
					points.append(at + way.rotated(deg_to_rad(-80 + i * 20)) * r)
				for i in range(7, 0, -1):
					var a := deg_to_rad(-80 + i * 20)
					points.append(at + way.rotated(a) * r - way * (9.0 * part[0] + 2.0) * cos(a))
				canvas.draw_colored_polygon(points, part[1])
		"wave":
			for k in 3:
				var h: float = (s.size + 6.0 - k * 5.0) * (0.85 + 0.15 * sin(s.age * 0.8))
				canvas.draw_colored_polygon([at + Vector2(-signf(s.v.x) * (8 - k), s.size * 0.5), at + Vector2(signf(s.v.x) * (3 - k), s.size * 0.5 - h), at + Vector2(signf(s.v.x) * (8 - k * 2), s.size * 0.5)], [Color("#a02838"), Color("#ff7a3c"), Color("#ffe890")][k])
		"shard":
			canvas.draw_colored_polygon([at + way * 8.0, at + side * 4.5, at - way * 7.0, at - side * 4.5], Color("#3a1a68"))
			canvas.draw_colored_polygon([at + way * 6.0, at + side * 3.0, at - way * 5.0, at - side * 3.0], Color("#ff8ae0"))
			canvas.draw_line(at - way * 3.0, at + way * 5.0, Color.WHITE, 1.0)
		"needle":
			canvas.draw_line(at - way * 11.0, at + way * 5.0, Color("#7a1c4c"), 4.0)
			canvas.draw_line(at - way * 10.0, at + way * 4.0, Color("#fff8c0"), 2.0)
		_:
			var r: float = s.size * 0.5
			var hot := Color("#ffb040") if s.clip == "ember" else Color(s.colour)
			canvas.draw_circle(at, r + 2.0, Color("#2a0f1c"))
			canvas.draw_circle(at, r + 1.0, Color("#e8483c") if s.clip == "ember" else hot)
			canvas.draw_circle(at, maxf(r - 1.0, 1.0), Color.WHITE if s.age / 4 % 2 == 0 else Color("#ffe890"))
