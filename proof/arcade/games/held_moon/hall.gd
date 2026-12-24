extends RefCounted
## The hall of The Held Moon, 2400 px of it, as data for kit/stage. The light is the moon, held in a claw of iron, the pendulum of a clock that stands still.
## From the left: the gate, the hall of the moon (key picture: camera at x 760, swing 0.55), galleries, then the hall is broken open: a drowned city under
## the real night and a far dial with one hand. The floor to stand on is FLOOR; the dark hours in it lie at hour_at(i).
##   bake:  godot --headless -s kit/stage/tools/stage.gd -- place=res://games/held_moon/hall.gd out=res://games/held_moon/art/hall

const FLOOR: int = 230                 # feet stand here
const LAKE: int = 200                  # the water behind the way
const WAY: int = 226                   # its lit lip
const HOME: int = 760
const FIGHT: Vector2i = Vector2i(712, 1288)        # px of the world where the fights are: here nothing near covers the floor that counts, or the moon
const NICHE: Vector2i = Vector2i(1058, 127)        # feet of the porter who is not painted: px of the layer "porters", see StgRoom.place_of()
const KEYHOLE: Vector2i = Vector2i(2178, 230)      # the lock in the way, before the far dial


static func place() -> Dictionary:
	return {
		"size": [2400, 270], "picture": [480, 270],
		"ramps": {
			"night": ["#0a0818", "#14122e", "#1b2246", "#1f3a5a", "#25586c", "#35797e", "#5a9f94", "#94c5a6", "#d3e3b2", "#fff5cc"],
			"moon": ["#4d2242", "#96484e", "#d0855a", "#eebf7e", "#fbe6b4", "#fffdf0"]},
		"light": {"pivot": [992, -330], "long": 430.0, "turn": 24.0, "depth": 0.9, "home": HOME, "rings": [92, 128, 215, 420], "cell": [10, 6],
			"rays": [[-74, 4], [-55, 3], [-20, 5], [14, 3], [43, 7], [66, 2.5]], "ray": [68, 330]},
		"layers": [
			{"name": "far", "depth": 0.2, "takes": [], "strokes": _far()},
			{"name": "mist", "depth": 0.28, "takes": ["ray"], "drift": 0.06, "wide": 900, "strokes": _mist()},
			{"name": "end", "depth": 0.35, "takes": ["ray"], "strokes": _end()},
			{"name": "wall", "depth": 0.6, "still": true, "pool": [418, 86, 27, 96, 260, 0.62, 1.35, 420], "strokes": _wall()},
			{"name": "porters", "depth": 0.85, "still": true, "takes": ["glow"], "top": 6, "strokes": _porters()},
			{"name": "lamps", "depth": 0.85, "still": true, "top": 6, "hang": _hanging()},
			{"name": "moon", "depth": 0.9, "light": [-76, -190, 152, 264], "strokes": _moon()},
			{"name": "lake", "water": [LAKE, WAY - LAKE], "glitter": "moon"},
			{"name": "way", "depth": 1.0, "still": true, "takes": ["glow"], "top": 6, "low": -1, "warm": 160, "strokes": _way()},
			{"name": "dust", "dust": 220, "to": 224},
			{"name": "heroes", "actors": true},
			{"name": "wet", "water": [FLOOR + 1, 5], "squeeze": 4.0, "stroke": 2, "hold": 0.4},
			{"name": "near", "depth": 1.35, "takes": [], "strokes": _near()}]}


## The real night: a few calm steps, a city whose roofs still stand out of the water, and the goal.
static func _far() -> Array:
	return [
		{"rect": [0, 0, 864, 270], "tone": 4},
		{"shape": [[-10, 52], [60, 44], [150, 50], [240, 38], [330, 46], [420, 30], [520, 40], [610, 28], [740, 40], [880, 34], [880, 270], [-10, 270]], "soft": true, "tone": 5},
		{"shape": [[-10, 96], [80, 88], [170, 98], [270, 84], [380, 92], [480, 72], [590, 82], [720, 70], [880, 80], [880, 270], [-10, 270]], "soft": true, "tone": 6},
		{"shape": [[-10, 140], [70, 134], [180, 142], [300, 132], [420, 140], [520, 130], [700, 120], [880, 130], [880, 270], [-10, 270]], "soft": true, "tone": 7},
		{"do": _dial(), "at": [684, 98]},
		# the city, two rows of it, far and less far
		{"do": [
			{"shape": [[0, 176], [0, 158], [6, 158], [6, 150], [10, 138], [14, 150], [14, 158], [30, 158], [30, 164], [46, 164], [46, 152], [52, 146], [58, 152], [58, 176]], "tone": 6},
			{"shape": [[70, 176], [70, 160], [88, 160], [88, 142], [90, 142], [92, 126], [94, 142], [96, 142], [96, 166], [112, 166], [112, 176]], "tone": 6}],
			"at": [4, 0], "times": 8, "by": [118, 0]},
		{"do": [
			{"shape": [[-22, 178], [-22, 156], [-12, 156], [-12, 118], [-14, 118], [-14, 114], [-6, 98], [-5, 84], [-4, 98], [4, 114], [4, 118], [2, 118], [2, 150], [20, 150], [24, 154], [24, 178]], "tone": 5},
			{"rect": [-9, 122, 2, 8], "tone": 7}, {"rect": [-4, 122, 2, 8], "tone": 7}, {"rect": [-12, 118, 1, 36], "tone": 6}, {"rect": [6, 158, 2, 5], "tone": 7}, {"rect": [12, 158, 2, 5], "tone": 7}],
			"at": [312, 0]},
		{"do": [
			{"shape": [[0, 178], [0, 160], [10, 152], [20, 160], [20, 164], [44, 164], [44, 140], [50, 132], [56, 140], [56, 178]], "tone": 5},
			{"rect": [48, 144, 1, 6], "tone": 7}, {"rect": [51, 144, 1, 6], "tone": 7}, {"rect": [44, 140, 1, 30], "tone": 6}],
			"at": [440, 0]},
		{"do": [{"arch": [0, 11, 158, 178], "ribs": [[0, 5, 5]], "hole": 7}, {"rect": [-17, 141, 34, 3], "tone": 5}], "at": [560, 0], "times": 4, "by": [27, 0]},
		{"do": [
			{"shape": [[0, 178], [0, 150], [4, 146], [22, 146], [26, 150], [26, 166], [60, 166], [66, 160], [72, 166], [72, 178]], "tone": 5}, {"rect": [5, 152, 2, 5], "tone": 7}, {"rect": [11, 152, 2, 5], "tone": 7}, {"rect": [17, 152, 2, 5], "tone": 7}],
			"at": [770, 0]},
		# the water it stands in
		{"rect": [0, 176, 864, 94], "tone": 6},
		{"rect": [0, 176, 864, 1], "tone": 8},
		{"do": [{"rect": [0, 179, 54, 1], "tone": 7}, {"rect": [70, 182, 30, 1], "tone": 7}, {"rect": [20, 185, 80, 1], "tone": 7}, {"rect": [96, 189, 40, 1], "tone": 7}, {"rect": [8, 193, 66, 1], "tone": 7}], "times": 7, "by": [142, 0]},
		{"do": [{"rect": [-38, 178, 76, 1], "tone": 8}, {"rect": [-26, 181, 48, 1], "tone": 8}, {"rect": [-34, 184, 60, 1], "tone": 8}, {"rect": [-14, 188, 40, 1], "tone": 8}, {"rect": [-24, 192, 34, 1], "tone": 8}], "at": [684, 0]}]


## A clock as tall as a hill. It has one hand.
static func _dial() -> Array:
	var out: Array = [
		{"shape": [[-34, 80], [-28, 20], [-20, -30], [20, -30], [28, 20], [34, 80]], "tone": 5}, {"shape": [[-34, 80], [-28, 20], [-24, 20], [-29, 80]], "tone": 6},
		{"rect": [-31, 44, 62, 2], "tone": 6}, {"rect": [-33, 60, 66, 2], "tone": 6}, {"arch": [0, 8, 66, 80], "ribs": [[0, 2, 6]], "hole": 4},
		{"shape": [[-13, -40], [0, -72], [13, -40]], "tone": 5}, {"shape": [[-13, -40], [0, -72], [-6, -40]], "tone": 6},
		{"ball": [0, 0, 46], "tone": 4}, {"ball": [0, 0, 44], "tone": 6}, {"ball": [0, 0, 41], "tone": 4}, {"ball": [0, 0, 39], "tone": 8}, {"ball": [2, 2, 37], "tone": 7},
		{"ball": [0, 0, 21], "tone": 8}, {"ball": [0, 0, 19], "tone": 7}]
	for i in 12:
		var way := Vector2.UP.rotated(i * PI / 6.0)
		var wide := 2.0 if i % 3 == 0 else 1.0
		out.append({"line": [_xy(way * 37.0), _xy(way * 25.0)], "wide": [wide, wide * 0.7], "tone": 4})
	var hand := Vector2.UP.rotated(deg_to_rad(-62))
	out.append({"line": [_xy(hand * -9.0), _xy(hand * 13.0)], "wide": [1.4], "tone": 2})
	out.append({"shape": [_xy(hand * 13.0), _xy(hand * 17.0 + hand.orthogonal() * 4.0), _xy(hand * 30.0), _xy(hand * 17.0 - hand.orthogonal() * 4.0)], "tone": 2})
	out.append_array([{"ball": [0, 0, 4.2], "tone": 2}, {"ball": [0, 0, 1.8], "tone": 8}])
	return out


static func _xy(p: Vector2) -> Array:
	return [p.x, p.y]


static func _mist() -> Array:
	var bank := func(x: float, y: float, r: float, h: float) -> Dictionary:
		return {"shape": [[x - r, 200], [x - r, y], [x - r * 0.7, y - h * 0.7], [x - r * 0.1, y - h], [x + r * 0.55, y - h * 0.75], [x + r, y - h * 0.1], [x + r, 200]], "tone": 7}
	return [bank.call(90, 184, 70, 9), bank.call(230, 188, 96, 11), bank.call(420, 186, 60, 7), bank.call(560, 189, 110, 12), bank.call(760, 185, 90, 9),
		{"do": [{"rect": [0, 0, 40, 1], "tone": 8}, {"rect": [12, 3, 60, 1], "tone": 8}, {"rect": [-20, 7, 50, 1], "tone": 8}], "at": [60, 186], "times": 6, "by": [146, 1]},
		{"cut": [0, 200, 900, 70]}]


## The far end of the hall: an arcade with a bridge the size of people. It ends where the hall is broken.
static func _end() -> Array:
	var out: Array = [
		{"rect": [0, 0, 792, 200], "tone": 5},
		{"joints": [0, 4, 792, 192], "brick": [15, 9], "seed": 3, "tone": 4},
		{"do": [
			{"arch": [0, 47, 118, 200], "ribs": [[0, 1, 7, 6], [1, 3, 6], [3, 4, 4], [4, 6, 5], [6, 7, 6, 5], [7, 9, 4]], "hole": true},
			{"rect": [-56, 162, 112, 3], "tone": 4}, {"rect": [-56, 160, 112, 2], "tone": 5}, {"rect": [-56, 155, 112, 1], "tone": 6},
			{"do": [{"rect": [0, 156, 1, 4], "tone": 5}], "at": [-54, 0], "times": 28, "by": [4, 0]},
			{"do": [{"arch": [0, 12, 176, 200], "ribs": [[0, 3, 5]]}], "at": [-30, 0], "times": 3, "by": [30, 0]}],
			"at": [112, 0], "times": 5, "by": [150, 0], "skip": []},
		{"do": [{"mould": [0, 113, 11], "rows": [[1, 2, 7], [2, 1, 5], [2, 0, 4]]}, {"mould": [0, 190, 10], "rows": [[2, 1, 6], [3, 2, 5], [5, 3, 4]]}], "at": [37, 0], "times": 6, "by": [150, 0]}]
	out.append({"cut": [[742, 0], [742, 20], [752, 34], [748, 52], [762, 70], [758, 96], [772, 112], [770, 140], [784, 156], [782, 178], [792, 186], [830, 200], [830, 0]]})
	# out in the open: what still stands of the near quarter, up to its roofs in the water
	out.append_array([
		{"do": [{"shape": [[0, 200], [0, 176], [16, 164], [34, 176], [34, 182], [60, 182], [60, 200]], "tone": 5}, {"line": [[0, 176], [16, 164], [34, 176]], "wide": [0.8], "tone": 7}, {"rect": [14, 180, 4, 7], "tone": 3}], "at": [872, 4]},
		{"do": [
			{"shape": [[-20, 200], [-16, 96], [-20, 88], [-18, 74], [-8, 70], [-4, 60], [6, 66], [12, 62], [14, 200]], "tone": 5}, {"line": [[-20, 200], [-16, 96], [-20, 88], [-18, 74], [-8, 70], [-4, 60]], "wide": [0.8], "tone": 7},
			{"arch": [-2, 6, 112, 136], "ribs": [[0, 1, 6, 4]], "hole": 7}, {"rect": [-20, 146, 34, 2], "tone": 4}, {"rect": [-20, 145, 34, 1], "tone": 6}, {"arch": [-2, 5, 160, 176], "ribs": [[0, 1, 6, 4]], "hole": 3}, {"joints": [-12, 78, 24, 60], "brick": [12, 9], "tone": 4, "on": [5]},
			{"shape": [[14, 200], [14, 170], [34, 160], [58, 158], [58, 200]], "tone": 5}, {"line": [[14, 170], [34, 160], [58, 158]], "wide": [0.7], "tone": 7}], "at": [1106, 0]}])
	return out


## Galleries in three storeys, the size of people, so that the wall becomes huge; an aisle below; high arches between.
static func _wall() -> Array:
	var gallery := {"do": [
		{"rect": [-2, -3, 170, 1], "tone": 6}, {"rect": [-2, -2, 170, 1], "tone": 4},
		{"do": [{"arch": [5.5, 3.3, 5.5, 20], "ribs": [[0, 1, 5]], "hole": 2}, {"rect": [2, 5, 1, 15], "tone": [2, 3], "on": [2]}, {"rect": [8, 5, 1, 15], "tone": [3, 2], "on": [2]}], "times": 15, "by": [11, 0]},
		{"rect": [-2, 20, 170, 1], "tone": 6}, {"rect": [-2, 21, 170, 1], "tone": 5}, {"rect": [-2, 22, 170, 1], "tone": 3}]}
	var aisle := {"do": [{"arch": [0, 15, 152, 200], "ribs": [[0, 2, 4], [2, 3, 6, 5], [3, 4, 3]], "hole": 2}, {"arch": [0, 15, 152, 200], "ribs": [], "hole": [1, 2], "on": [2]},
		{"arch": [0, 11, 154, 200], "hole": 1}, {"arch": [-2, 5, 160, 200], "hole": 2}, {"rect": [-7, 199, 12, 1], "tone": 3}]}
	var out: Array = [
		{"rect": [0, 0, 1180, 200], "tone": 4},
		{"joints": [0, 2, 1180, 196], "brick": [21, 12], "seed": 5, "tone": 3},
		{"do": [gallery.merged({"at": [0, 14]}), gallery.merged({"at": [0, 60]}), gallery.merged({"at": [0, 106]}), aisle.merged({"at": [23, 0], "times": 4, "by": [42, 0]})], "at": [9, 0], "times": 4, "by": [344, 0]},
		{"do": [
			{"arch": [0, 74, 92, 200], "ribs": [[0, 1, 7, 5], [1, 2, 6, 5], [2, 3, 3], [3, 6, 5, 4], [6, 7, 6, 4], [7, 8, 3], [8, 10, 4], [10, 11, 6, 5], [11, 13, 3]], "hole": true}],
			"at": [264, 0], "times": 3, "by": [344, 0]}]
	for x: int in [184, 344, 528, 688, 872, 1032]:
		out.append_array([{"mould": [x, 89, 7], "rows": [[2, 3, 6], [2, 2, 4], [3, 1, 5], [1, 1, 3]]}, {"mould": [x, 188, 6], "rows": [[3, 1, 5], [2, 2, 6], [4, 3, 4], [3, 4, 5]]}])
	# broken open: the edge of the wall in big steps, light on the broken faces; a pier that still stands
	out.append_array([
		{"cut": [[1096, 0], [1100, 18], [1112, 26], [1108, 50], [1126, 62], [1122, 90], [1138, 98], [1136, 130], [1152, 140], [1150, 168], [1166, 176], [1172, 200], [1236, 200], [1236, 0]]},
		{"line": [[1096, 0], [1100, 18], [1112, 26], [1108, 50], [1126, 62], [1122, 90], [1138, 98], [1136, 130], [1152, 140], [1150, 168], [1166, 176], [1172, 200]], "wide": [1.0], "tone": 6, "on": [4, 5, 3, 2]},
		{"do": [
			{"shape": [[-14, 200], [-12, 96], [-15, 80], [-28, 58], [-46, 42], [-42, 38], [-20, 48], [-6, 62], [2, 60], [8, 72], [14, 66], [13, 200]], "tone": 4},
			{"shape": [[13, 200], [14, 66], [10, 70], [9, 200]], "tone": 3}, {"line": [[-46, 40], [-26, 56], [-13, 80], [-11, 96], [-12, 200]], "wide": [0.9], "tone": 6},
			{"joints": [-9, 84, 18, 112], "brick": [12, 12], "seed": 2, "tone": 3},
			{"mould": [0, 92, 12], "rows": [[2, 4, 6], [2, 3, 3], [2, 1, 5]]}, {"mould": [0, 186, 12], "rows": [[2, 2, 6], [4, 4, 4], [8, 7, 3]]}], "at": [1268, 0]},
		{"shape": [[1176, 200], [1180, 190], [1196, 186], [1208, 192], [1226, 190], [1236, 200]], "tone": 4}, {"shape": [[1180, 190], [1196, 186], [1208, 192], [1196, 189]], "tone": 6}])
	return out


## Stone porters carry this arch. Their niches are the dark places in the picture.
static func _porters() -> Array:
	var niche := {"do": [
		{"pillar": [-13, 26, 204], "tones": [1, 2, 4, 3, 3, 2, 1, 2, 3, 4, 3, 2, 1, 2, 3, 4, 3, 2, 1, 2, 3, 4, 3, 2, 1, 1]},
		{"rect": [-28, 24, 56, 104], "tone": 2}, {"rect": [-26, 26, 52, 102], "tone": 0}, {"rect": [20, 30, 6, 98], "tone": [1, 0]}, {"rect": [-26, 30, 6, 98], "tone": [0, 1]},
		{"rect": [-28, 24, 1, 104], "tone": [3, 5]}, {"rect": [27, 24, 1, 104], "tone": [5, 3]},
		{"mould": [0, 18, 24], "rows": [[1, 7, 6], [2, 7, 4], [2, 5, 2], [2, 4, 4], [2, 3, 2]]},
		{"mould": [0, 126, 24], "rows": [[1, 6, 6], [2, 6, 4], [2, 4, 2], [2, 2, 4], [3, -5, 2], [2, -9, 3]]},
		{"mould": [0, 188, 13], "rows": [[2, 1, 4], [4, 2, 2], [1, 4, 5], [9, 5, 2]]}]}
	var ribs := [[0, 1, 5, 4], [1, 3, 3], [3, 4, 1], [4, 8, 2], [8, 9, 4, 3], [9, 12, 3], [12, 13, 1], [13, 18, 2], [18, 19, 3], [19, 24, 1]]
	return [
		{"rect": [0, 0, 1430, 203], "tone": 2},
		{"do": [{"arch": [0, 172, 26, 203], "ribs": ribs, "hole": true}], "at": [128, 0], "times": 4, "by": [372, 0]},
		niche.merged({"at": [314, 0], "times": 4, "by": [372, 0]}),
		{"do": [_porter()], "at": [314, 0], "times": 4, "by": [372, 0], "skip": [2]},      # one has already stepped down, or will: NICHE
		# the last arch has fallen: its first stones still reach out
		{"cut": [1470, 0, 700, 203]}, {"cut": [[1458, 0], [1458, 14], [1470, 30], [1480, 30], [1480, 0]]},
		{"shape": [[1452, 18], [1458, 0], [1500, 0], [1494, 8], [1482, 7], [1474, 16], [1464, 14]], "tone": 2}, {"line": [[1500, 0], [1494, 8], [1482, 7], [1474, 16], [1464, 15]], "wide": [0.9], "tone": 5}]


## The foe itself, still asleep in the wall: the same body as in the game, painted by kit/draw and told in the steps of the hall. Calm, few tones.
static func _porter() -> Dictionary:
	var body := DrwBody.open("res://kit/draw/bodies/drw_porter.gd")
	body.data = body.data.duplicate(true)
	var idle := DrwMove.make(body.data.moves.idle, body.data.poses, body.data.moves)
	var sides: Array[Image] = []
	for from: float in [-0.6, 0.6]:            # moonlight from the left, and from the right
		body.data.lamp = [from, -0.55, 0.42]
		sides.append(body.paint(DrwTake.of(body, idle).stances[0], Vector2i(80, 110), Vector2(40, 106)).image())
	var tones := {"150a1e": 0}
	for r: Array in [["stone", [1, 2, 3, 5, 6]], ["moss", [1, 2, 3, 4, 5]], ["ember", [0, 0, 1, 1, 1]]]:
		for i in 5:
			tones[(body.data.ramps[r[0]][i] as String).trim_prefix("#")] = r[1][i]
	return {"picture": sides[0], "right": sides[1], "at": [-40, 21], "tones": tones}


static func _hanging() -> Array:
	var out: Array = []
	for t: Array in [["lamp", 92, 74], ["lamp", 206, 58], ["lamp", 112, 34], ["lamp", 462, 58], ["cloth", 740, 84], ["lamp", 852, 58], ["lamp", 758, 34], ["bell", 966, 46], ["lamp", 1130, 66], ["chain", 1146, 96], ["lamp", 1220, 40], ["bell", 1338, 52], ["chain", 1488, 44]]:
		out.append({"kind": t[0], "at": [t[1], -2], "long": t[2]})
		if t[0] == "cloth":
			out[-1].merge({"tones": [3, 2, 5, 3, 2, 5, 3], "wide": [10, 11, 12, 13]})
	return out


## A dead world in an iron claw. Calm: one flat sea that runs across it, a small bright crater; no marks that could look back at us.
static func _moon() -> Array:
	var iron: Array = [
		{"rect": [-3.4, -190, 6.8, 130], "tone": "moon 0"}, {"rect": [-1.6, -190, 3.8, 130], "tone": 1}, {"rect": [1.2, -190, 1, 130], "tone": "moon 1"}]
	for y: int in [-86, -110, -134, -158, -182]:
		iron.append_array([{"rect": [-5, y, 10, 4], "tone": "moon 0"}, {"rect": [-3, y + 1, 7, 1.5], "tone": "moon 1"}])
	for f: int in [-1, 1]:
		var talon := [[5 * f, -71], [34 * f, -58], [57 * f, -36], [65 * f, -4], [58 * f, 18]]
		iron.append_array([{"line": talon, "wide": [3.4, 4.2, 3.6, 2.6, 0.3], "tone": "moon 0"}, {"line": talon, "wide": [1.6, 2.0, 1.6, 1.1, 0.1], "tone": 1},
			{"line": talon.map(func(p: Array) -> Array: return [p[0] - 1.2 * f, p[1] + 1.4]), "wide": [0.45, 0.5, 0.4, 0.2], "tone": "moon 1"}])
	iron.append_array([
		{"line": [[0, -70], [5, -50], [7, -30], [4, -14]], "wide": [3.6, 3.4, 2.2, 0.3], "tone": "moon 0"}, {"line": [[0, -70], [5, -50], [7, -30], [4, -14]], "wide": [1.6, 1.5, 0.9, 0.1], "tone": 1},
		{"shape": [[-15, -62], [-11, -72], [-5, -75], [-5, -81], [5, -81], [5, -75], [11, -72], [15, -62], [7, -65], [0, -59], [-7, -65]], "tone": "moon 0"},
		{"shape": [[-11, -66], [-8, -71], [-3, -73], [-3, -79], [3, -79], [3, -73], [9, -71], [12, -66], [6, -68], [0, -63], [-6, -68]], "tone": 1},
		{"shape": [[1, -79], [3, -79], [3, -73], [9, -71], [12, -66], [7, -69], [1, -71]], "tone": "moon 2"}])
	return [
		{"ball": [0, 0, 64], "tone": "moon 2"},
		{"ball": [-3, -3, 61.5], "tone": "moon 3"}, {"ball": [-6, -6, 58], "tone": "moon 4"},
		{"shape": [[-60, -26], [-44, -40], [-26, -38], [-14, -24], [2, -18], [14, -4], [32, 0], [48, 14], [58, 32], [40, 52], [24, 44], [16, 30], [-2, 26], [-16, 12], [-32, 6], [-48, -8]], "soft": true, "tone": "moon 3", "on": ["moon 4"]},
		{"ball": [38, -26, 3.2], "tone": "moon 3"}, {"ball": [39, -25, 2.2], "tone": "moon 5"}, {"ball": [46, -17, 1.8], "tone": "moon 3"}] + iron


## The near arch against the light, and the way: wet slabs, a lit lip, a face with the hours in it.
static func _way() -> Array:
	var ribs := [[0, 1, 3, 2], [1, 2, 3, 2], [2, 4, 2], [4, 6, 1], [6, 7, 0], [7, 11, 1], [11, 12, 3, 2], [12, 15, 2], [15, 17, 1], [17, 18, 0], [18, 24, 1]]
	var out: Array = [{"rect": [0, 0, 1716, WAY], "tone": 1}]
	for bay: Array in [[28, 216], [494, 202], [1004, 260], [1498, 186]]:           # middle, half; the third is the widest: the moon swings in it, see FIGHT
		out.append_array([{"arch": [bay[0], bay[1], 2, WAY], "ribs": ribs}, {"arch": [bay[0], bay[1], 2, WAY], "ribs": [[0, 1, "moon 2", "moon 1"]], "hole": true, "away": 3}])
	out.append_array([
		{"cut": [[1704, 0], [1704, 30], [1712, 44], [1706, 80], [1718, 92], [1714, 150], [1726, 168], [1760, 200], [1760, 0]]},
		{"rect": [0, WAY, 2400, 44], "tone": 1}, {"rect": [0, WAY, 2400, 9], "tone": 2},
		{"rect": [0, WAY, 2400, 1], "tone": "moon 4", "away": 5}, {"do": [{"rect": [0, WAY + 1, 10, 1], "tone": 5, "away": 3}], "times": 160, "by": [15, 0]},
		{"do": [{"rect": [3, WAY + 2, 14, 1], "tone": 4, "away": 3}, {"rect": [6, WAY + 3, 8, 1], "tone": 3, "away": 2}], "times": 93, "by": [26, 0]}])
	for i in 93:
		out.append({"line": [[i * 26, WAY + 1], [i * 26 + (i % 5 - 2) * 0.5, WAY + 9]], "wide": [0.5], "tone": 1})
	out.append_array([{"rect": [0, WAY + 9, 2400, 1], "tone": 5}, {"rect": [0, WAY + 10, 2400, 1], "tone": 3}, {"rect": [0, WAY + 11, 2400, 2], "tone": 2}, {"rect": [0, WAY + 13, 2400, 1], "tone": 0}])
	for i in 60:
		var x := i * 40
		out.append_array([{"rect": [x + 37, WAY + 14, 3, 30], "tone": 0}, {"rect": [x, WAY + 14, 37, 1], "tone": 2}, {"rect": [x + 36, WAY + 14, 1, 30], "tone": [1, 2]}])
		if absi(x + 18 - KEYHOLE.x) < 20:
			out.append_array(_keyhole())
			continue
		var word := hour(i % 12 + 1)
		out.append({"stamp": word, "at": [hour_at(i).x - word[0].length() / 2, hour_at(i).y - 6], "tone": "moon 0", "away": 3})
	return out


## A round lock of brass in the way, for a key as long as she is tall.
static func _keyhole() -> Array:
	return [{"do": [{"rect": [-22, WAY + 14, 41, 1], "tone": 2}, {"ball": [0, WAY + 28, 11], "tone": "moon 0"}, {"ball": [0, WAY + 27.5, 10.4], "tone": "moon 1"}, {"ball": [0, WAY + 28, 9], "tone": 1},
		{"ball": [0, WAY + 26, 2.4], "tone": "moon 2"}, {"shape": [[-1, WAY + 27], [1, WAY + 27], [2.4, WAY + 34], [-2.4, WAY + 34]], "tone": "moon 2"}, {"rect": [-7, WAY, 14, 9], "tone": 1}, {"rect": [-7, WAY, 14, 1], "tone": "moon 3"}, {"rect": [-2, WAY + 2, 4, 7], "tone": 0}],
		"at": [KEYHOLE.x, 0]}]


## The middle of the i-th hour in the face of the way; i % 12 == 0 is the first hour.
static func hour_at(i: int) -> Vector2i:
	return Vector2i(i * 40 + 18, 253)


## An hour as rows of letters, to paint it dark into the stone and to light it in the game.
static func hour(n: int) -> Array[String]:
	var out: Array[String] = []
	for d in 12:
		var row := ""
		for c: String in ["", "I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII"][n]:
			var slope: float = {"I": 0.0, "V": 0.27, "X": 0.55}[c]
			var on := [int(d * slope), 6 - int(d * slope)] if c != "I" else ([1] if d > 0 and d < 11 else [0, 1, 2])
			for x in 3 if c == "I" else 7:
				row += "X" if x in on else "."
			row += "."
		out.append(row.left(-1))
	return out


## Black shapes with one thin edge: they frame and never stand before the fight.
static func _near() -> Array:
	var drum := {"do": [
		{"shape": [[-34, 270], [-32, 256], [-27, 252], [22, 246], [30, 250], [36, 270]], "tone": 0}, {"line": [[-32, 256], [-27, 252], [22, 246], [30, 250]], "wide": [0.6], "tone": "moon 1", "away": 3},
		{"do": [{"line": [[0, 253], [2, 270]], "wide": [0.6], "tone": 1}], "at": [-20, 0], "times": 5, "by": [10, 0]}]}
	var pier := {"do": [{"rect": [-15, 0, 30, 270], "tone": 0}, {"rect": [-16, 0, 1, 270], "tone": 2}, {"rect": [15, 0, 1, 270], "tone": 2}, {"rect": [-7, 0, 1, 270], "tone": 1}, {"rect": [6, 0, 1, 270], "tone": 1}]}
	return [drum.merged({"at": [440, 0]}), drum.merged({"at": [900, 6]}), drum.merged({"at": [1640, 4], "flip": true}), drum.merged({"at": [2180, 2]}), drum.merged({"at": [3030, 0], "flip": true}),
		pier.merged({"at": [760, 0]}), pier.merged({"at": [1880, 0]})]
