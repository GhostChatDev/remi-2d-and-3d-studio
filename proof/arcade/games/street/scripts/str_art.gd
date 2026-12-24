class_name StrArt
extends RefCounted
## Sheets, portraits and costumes of the fighters. Costume 0 is their own, 1 the second one, 2 a shadow made of night.

const FOLDER: String = "res://games/street/art/"
const DUSK: Array[String] = ["#0b0718", "#1c1138", "#38215f", "#6a3f9c", "#b98ae0", "#f2dcff"]

static var _costumes: Dictionary = {}
static var _faces: Dictionary = {}
static var _eyes: Dictionary = {}


static func sheet(id: String) -> SprSheet:
	return SprSheet.open(FOLDER + id)


## Kept here: a picture nobody holds is gone before it is drawn.
static func portrait(id: String, mood: String) -> Texture2D:
	var key := id + mood
	if not _faces.has(key):
		_faces[key] = load("%s%s_%s.png" % [FOLDER, id, mood])
	return _faces[key]


static func colors(id: String, costume: int) -> PackedColorArray:
	var own := sheet(id).palette
	if costume == 0:
		return own
	var key := "%s%d" % [id, costume]
	if not _costumes.has(key):
		var out := PackedColorArray()
		if costume == 1:
			for c: String in JSON.parse_string(FileAccess.get_file_as_string(FOLDER + id + ".json")).costume:
				out.append(Color(c))
		else:
			out = dusk(own)
		_costumes[key] = out
	return _costumes[key]


## Middle of the face in a portrait, for small windows: so many rows below the crown (a crest and a bun stand above it).
static func eyes(id: String, mood: String) -> Vector2:
	var key := id + mood
	if not _eyes.has(key):
		var image := portrait(id, mood).get_image()
		var top := 0
		while top < 100 and image.get_region(Rect2i(0, top, image.get_width(), 1)).is_invisible():
			top += 1
		var sum := 0.0
		var many := 0
		for y in range(top + 24, top + 52):
			for x in image.get_width():
				if image.get_pixel(x, y).a > 0.5:
					sum += x
					many += 1
		_eyes[key] = Vector2(roundf(sum / maxi(1, many)) + (8.0 if id == "suna" else 4.0), top + 32.0 + {"juno": 14.0, "vesna": 9.0}.get(id, 2.0))
	return _eyes[key]


## Every colour by its light only, on a scale from night to pale violet.
static func dusk(from: PackedColorArray) -> PackedColorArray:
	var out := PackedColorArray()
	for c in from:
		var light := clampf(SprPalette.lab(c).x * 1.05, 0.0, 0.999) * (DUSK.size() - 1)
		out.append(Color(DUSK[int(light)]).lerp(Color(DUSK[int(light) + 1]), fmod(light, 1.0)))
	return out


static func material(id: String, costume: int) -> ShaderMaterial:
	return SprPalette.swap_material(sheet(id).palette, colors(id, costume))


## A portrait in the colours of a costume: 32 paints of its own, so the change goes by the nearest colour of the sheet.
static func face(id: String, mood: String, costume: int) -> Texture2D:
	if costume == 0:
		return portrait(id, mood)
	var key := "%s%s%d" % [id, mood, costume]
	if not _faces.has(key):
		var image := portrait(id, mood).get_image()
		image.convert(Image.FORMAT_RGBA8)
		var own := sheet(id).palette
		var to := colors(id, costume)
		var known := {}
		for y in image.get_height():
			for x in image.get_width():
				var c := image.get_pixel(x, y)
				if c.a < 0.5:
					continue
				var code := c.to_rgba32()
				if not known.has(code):
					if costume == 2:
						known[code] = dusk([c])[0]
					else:
						var lab := SprPalette.lab(c)
						var best := 0
						for i in own.size():
							if lab.distance_squared_to(SprPalette.lab(own[i])) < lab.distance_squared_to(SprPalette.lab(own[best])):
								best = i
						known[code] = to[best]
				image.set_pixel(x, y, known[code])
		_faces[key] = ImageTexture.create_from_image(image)
	return _faces[key]
