extends TestKit
## The baked sheets of the games show the poses: no picture stands twice in a blow, and no wind-up shows the blow already.

const SHEETS: Dictionary = {
	"games/blade/art/": ["brasko", "gatekeeper", "husk", "ilvane", "marksman", "mirelle", "ram", "sael", "vesper"],
	"games/castle/art/": ["hero", "footman", "archer", "plate", "maid", "cook", "butler", "doorman", "archivist", "host", "librarian", "flitter", "hound", "wickling", "crawler", "biter", "sitter", "tallow"]}
const AIMED: Array[String] = ["shoot"]                              # an aimed gun has no wind-up: it stands still until it kicks
const TWICE: float = 0.02                                          # of the outline


func run() -> void:
	for folder: String in SHEETS:
		var twice: Array[String] = []
		var early: Array[String] = []
		var blows := 0
		for name: String in SHEETS[folder]:
			var art := SprSheet.open("res://" + folder + name)
			var image := art.texture.get_image()
			image.decompress()
			for clip: String in art.clips:
				if art.has(clip, "loop"):
					continue
				var row: Array = []
				for phase: String in ["startup", "active", "recovery", "stun"]:
					for f: Array in art.clips[clip].get(phase, []):
						row.append([phase, f])
				for i in row.size() - 1:
					var way := _change(image, row[i][1], row[i + 1][1])
					if way < TWICE and not (clip in AIMED and row[i][0] == "startup"):
						twice.append("%s %s: %s and the next (%.3f)" % [name, clip, row[i][0], way])
					if row[i][0] == "startup" and row[i + 1][0] == "active" and not clip in AIMED:
						blows += 1
						if way < 0.12:
							early.append("%s %s (%.2f)" % [name, clip, way])
		check(twice.is_empty(), "%s: no picture twice, one after the other: %d %s" % [folder, twice.size(), twice.slice(0, 6)])
		check(blows > 15 and early.is_empty(), "%s: in none of %d blows the wind-up shows the hit already: %d %s" % [folder, blows, early.size(), early.slice(0, 6)])


## How much of the outline differs, as a part of the first one's area; both stand on the same feet.
func _change(image: Image, a: Array, b: Array) -> float:
	var box := Rect2i(-int(a[4]), -int(a[5]), a[2], a[3]).merge(Rect2i(-int(b[4]), -int(b[5]), b[2], b[3]))
	var area := 0
	var other := 0
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			var in_a := _covers(image, a, x, y)
			area += int(in_a)
			other += int(in_a != _covers(image, b, x, y))
	return float(other) / maxi(area, 1)


func _covers(image: Image, f: Array, x: int, y: int) -> bool:
	var at := Vector2i(x + int(f[4]), y + int(f[5]))
	return at.x >= 0 and at.y >= 0 and at.x < f[2] and at.y < f[3] and image.get_pixel(int(f[0]) + at.x, int(f[1]) + at.y).a > 0.5
