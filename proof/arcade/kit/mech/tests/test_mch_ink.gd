extends TestKit
## The painter of machines: every stroke paints, the same wounds stay where they are, burnt is dark.

const SAMPLES: Dictionary = {"poly": [-20, -10, 20, -10, 16, -30, -16, -30], "soft": [-20, -10, 20, -10, 16, -30, -16, -30], "tube": [0, 0, 5, 24, 0, 4],
	"ball": [0, -10, 9], "wheel": [0, -10, 9], "lamp": [0, -10, 6], "bolts": [-6, 0, 0, 0, 6, 0], "seam": [-10, 0, 10, 0], "slit": [0, 0, 8, 3],
	"grille": [0, 0, 24, 8, 5], "track": [-24, 24, -8, 8], "leg": [0, -26, 0, 0, 16, 18, 1, 4, 0.0, 7]}


func run() -> void:
	_strokes()
	_wounds()


func _strokes() -> void:
	check(SAMPLES.keys() == Array(MchPaint.WORDS), "every stroke is tried")
	var ramps := MchPaint.ramps({"ramps": [["#1d1330", "#5a4038", "#a87c58", "#e0c89c"]]})
	var few: Array[String] = []
	for word: String in SAMPLES:
		var plate := {"shape": [["poly", 0, [-26, -34, 26, -34, 26, 4, -26, 4]]]} if word in ["bolts", "seam", "slit"] else {"shape": []}
		var bare := MchPaint.part(plate, ramps).image.get_data() as PackedByteArray if not plate.shape.is_empty() else PackedByteArray()
		plate.shape.append([word, 0, SAMPLES[word]])
		var one := MchPaint.part(plate, ramps)
		if one.image.get_data() == bare or one.image.get_used_rect().get_area() < 100 or one.image.get_used_rect().size.x > one.image.get_width() - 4:
			few.append(word)
	check(few.is_empty(), "each paints something, and nothing is cut off at the side: %s" % [few])
	var turned := MchPaint.part({"shape": [["tube", 0, SAMPLES.tube, "mouth"]]}, ramps, {"angle": -PI * 0.5})
	check(turned.image.get_height() > turned.image.get_width() and turned.middle.y > turned.image.get_height() * 0.6, "a barrel turned up stands over its joint")


## Painted now, small: two wounds are the first of three.
func _wounds() -> void:
	var ramps := MchPaint.ramps({"ramps": [["#1d1330", "#5a4038", "#a87c58", "#e0c89c"]]})
	var part := {"id": "hull", "shape": [["poly", 0, [-30, -10, 30, -10, 24, -40, -24, -40]]]}
	var whole := MchPaint.part(part, ramps)
	var places := MchWound.places(whole.image, whole.middle, 7, 3)
	check(places == MchWound.places(whole.image, whole.middle, 7, 5).slice(0, 3), "more wounds are the old ones and new ones")
	var two := MchPaint.part(part, ramps)
	var three := MchPaint.part(part, ramps)
	MchWound.tear(two.image, two.middle, places.slice(0, 2), ramps)
	MchWound.tear(three.image, three.middle, places, ramps)
	var a := MchWound.changed(whole.image, two.image)
	check(a > 0.04, "two bites change %d %% of a plate" % int(a * 100))
	var inside: Vector2i = Vector2i((whole.middle + Vector2(places[2].x, places[2].y)).round())
	check(two.image.get_pixelv(inside) != three.image.get_pixelv(inside), "the third one opens the middle")
	var black := MchPaint.part(part, ramps)
	MchWound.burn(black.image, 7)
	check(_light(black.image) < _light(whole.image) * 0.6, "burnt it is dark: %.2f instead of %.2f" % [_light(black.image), _light(whole.image)])


func _light(im: Image) -> float:
	var all := 0.0
	var n := 0
	for y in im.get_height():
		for x in im.get_width():
			if im.get_pixel(x, y).a > 0.0:
				all += im.get_pixel(x, y).get_luminance()
				n += 1
	return all / maxi(n, 1)
