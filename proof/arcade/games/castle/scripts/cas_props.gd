class_name CasProps
extends RefCounted
## Small things of a room: candles that break, what falls out of them, and things that wait to be taken.


## A candle on the floor (or on the wall). A blow puts it out; what falls out is for the game.
class Candle:
	extends ActBody
	signal broke(candle: Candle)
	var on_wall: bool = false
	var box_: ActBox
	var clock: int = 0

	static func make(at: Vector2, wall_: bool) -> Candle:
		var c := Candle.new()
		c.on_wall = wall_
		c.size = Vector2i(10, 18)
		c.position = at
		c.clock = int(at.x) * 7
		return c

	func _init() -> void:
		super()
		box_ = ActBox.make(self, ActBox.NEUTRAL, _take)
		add_child(box_)

	func _physics_process(_delta: float) -> void:
		if ActStep.running():
			clock += 1
			if clock % 5 == 0:
				queue_redraw()

	## Only the hero breaks it. A drop on it counts as a hit, so he bounces; a cut goes through.
	func _take(hit: Dictionary) -> String:
		var from: Variant = hit.get("from")
		if from == null or not is_instance_valid(from) or not from is ActHero:
			return "miss"
		box_.on = false
		ActJuice.burst(middle() - Vector2(0, 6), 7, Color("#ffb040"))
		SndBox.play("hit_light", position, 0.2)
		broke.emit(self)
		queue_free()
		return "hit" if hit.get("name") == "drop" else "miss"

	func _draw() -> void:
		var lick := clock / 5 % 4
		var line := Color("#1a1018")
		if on_wall:
			draw_rect(Rect2(-6, -4, 12, 3), line)
			draw_rect(Rect2(-5, -3, 10, 1), Color("#d8a848"))
			draw_rect(Rect2(-1, -2, 2, 4), Color("#8a5a30"))
		else:
			draw_rect(Rect2(-5, -3, 10, 3), line)
			draw_rect(Rect2(-4, -2, 8, 1), Color("#d8a848"))
		var foot := -4.0 if on_wall else -3.0
		draw_rect(Rect2(-3, foot - 9, 6, 9), line)
		draw_rect(Rect2(-2, foot - 8, 4, 8), Color("#e8dcc0"))
		draw_rect(Rect2(-2, foot - 8, 1, 8), Color("#fffbe8"))
		draw_rect(Rect2(1, foot - 6, 1, 4), Color("#b8a080"))
		CasProps.flame(self, Vector2(0, foot - 9), lick)


## Four frames of a small flame; `at` is the wick.
static func flame(on: CanvasItem, at: Vector2, frame: int, c: Color = Color("#ff8a2a")) -> void:
	var lean: float = [0.0, 1.0, 0.0, -1.0][frame % 4]
	var tall: float = [5.0, 4.0, 6.0, 4.0][frame % 4]
	on.draw_rect(Rect2(at + Vector2(-2, -4), Vector2(4, 4)), c)
	on.draw_rect(Rect2(at + Vector2(-1 + lean, -tall - 1), Vector2(2, tall)), c.lerp(Color("#ffd860"), 0.4))
	on.draw_rect(Rect2(at + Vector2(-1, -3), Vector2(2, 3)), Color("#fff6c8"))


## A thing to take: an item, an ability, a name, a key ... It floats and shines.
static func draw_thing(on: CanvasItem, sort: String, id: String, at: Vector2, clock: int) -> void:
	var p := (at + Vector2(0, -9 + sin(clock * 0.06) * 2.0)).round()
	var line := Color("#140c1c")
	var c := Color("#ffe08a")
	if CasArms.ALL.has(id) or CasArms.THROWN.has(id):
		c = CasArms.colour(id)
	elif sort == "ability":
		c = Color("#8ae8ff")
	elif sort == "name":
		c = Color("#fff4dc")
	on.draw_circle(p, 11.0 + sin(clock * 0.1), Color(c, 0.16))
	on.draw_circle(p, 7.0, Color(c, 0.22))
	for i in 4:
		var a := clock * 0.03 + TAU * i / 4.0
		var far := 9.0 + 2.0 * sin(clock * 0.1 + i)
		on.draw_rect(Rect2((p + Vector2(cos(a), sin(a)) * far).round(), Vector2.ONE), Color(c, 0.8))
	icon(on, id if sort != "name" else "name", p, c, line)


## 11 x 11 px pictures, drawn by rule: a dark plate under a light shape.
static func icon(on: CanvasItem, id: String, p: Vector2, c: Color, line: Color = Color("#140c1c")) -> void:
	var rows: PackedStringArray = ICONS.get(id, ICONS.get(_family(id), ICONS.item))
	for y in rows.size():
		for x in rows[y].length():
			var s := rows[y][x]
			if s != ".":
				var colour: Color = {"o": line, "x": c, "w": Color.WHITE, "d": c.darkened(0.45), "r": Color("#d83a50"), "g": Color("#d8a848")}[s]
				on.draw_rect(Rect2(p + Vector2(x - 6, y - 6), Vector2.ONE), colour)


static func _family(id: String) -> String:
	if CasThings.GEAR.has(id):
		return CasThings.GEAR[id].slot
	return "ability" if CasThings.ABILITIES.has(id) else "item"


const ICONS: Dictionary = {
	"item": [".ooooooooo.", ".oxxxxxxxo.", ".oxwxxxxxo.", ".oxxxxxxxo.", ".oxxxxxxdo.", ".oxxxxxddo.", ".ooooooooo."],
	"blade": [".........oo", "........oxo", ".......oxwo", "......oxwo.", ".....oxwo..", ".oo.oxwo...", ".ogoxwo....", "..ogwo.....", ".ogogo.....", "oro.ooo....", "ooo........"],
	"knife": ["...........", "........oo.", ".......oxo.", "......oxwo.", ".....oxwo..", "....oxwo...", "..oogwo....", ".odogo.....", "oddoo......", "odo........", "ooo........"],
	"lance": [".......oooo", ".......oxxo", "......oxwxo", "......oxxoo", ".....ogoo..", "....ogo....", "...ogo.....", "..ogo......", ".ogo.......", "ogo........", "oo........."],
	"maul": ["....ooooo..", "...oxxxxxo.", "...oxwwxdo.", "...oxxxxdo.", "...ooooooo.", "....ogo....", "....ogo....", "....ogo....", "....ogo....", "....ooo...."],
	"rope": ["..ooooo....", ".oxxxxxo...", "oxxoooxxo..", "oxo...oxo..", "oxo...oxo..", ".oxo.oxxo..", "..ooxxxo...", "...ogggo...", "..ogggggo..", "..ooooooo.."],
	"chime": [".........oo", "........oxo", ".......oxwo", "..oo..oxwo.", ".oxxooxwo..", ".oxwxxwo...", "..oxwwo....", "..ogxxoo...", ".ogogoxxo..", "ogo.oo.oo..", "oo........."],
	"taper": ["...........", "o.......oo.", "xooooooorxo", "xwwwwwwwgwx", "xoooooooorx", "o.......oo.", "...o.......", "..oxwooorro", "...ooooooo."],
	"oil": ["....ooo....", "....ogo....", "...ooooo...", "...oxwxo...", "..oxrrrxo..", ".oxrggrrxo.", ".oxrgwgrxo.", ".oxrrgrrdo.", "..oxxxxdo..", "...ooooo..."],
	"halo": ["...ooooo...", "..oxxxxxo..", ".oxxwwwxxo.", "oxxwooowxxo", "oxwo...owdo", "oxwo...owdo", "oxxwooowddo", ".oxxxxxddo.", "..oxxxdo...", "...oooo...."],
	"moths": ["...ooooo...", "...ogggo...", "..oxxxxxo..", ".ox..w..xo.", ".ox.www.xo.", ".ox..w..xo.", ".oxw...wxo.", ".oxwww..xo.", "..oxxxxxo..", "...ooooo..."],
	"bell": ["....ooo....", "....ogo....", "...oxxxo...", "..oxwxxdo..", "..oxwxxdo..", "..oxwxxdo..", ".oxwxxxxdo.", ".oxxxxxddo.", ".ooooooooo.", "....ogo....", "....ooo...."],
	"guard": ["ooooooooooo", "oxxxxgxxxxo", "oxwwxgxxxdo", "oxwxxgxxxdo", "oggggrggggo", "oxwxxgxxxdo", ".oxxxgxxdo.", ".oxxxgxxdo.", "..oxxgxdo..", "...oogoo...", ".....o....."],
	"thorn": [".....o.....", "....oxo....", "....oxo..o.", ".o..oxo.oxo", "oxo.oxoooxo", "oxoowxxoxxo", "oxxoxxxoxxo", "oxxxxxxxxxo", "ooooooooooo"],
	"heart": [".oooo.oooo.", "orrrrorrrro", "orwwrrrrrro", "orwrrrrrrro", "orrrrrrrrro", ".orrrrrrro.", "..orrrrro..", "...orrro...", "....oro....", ".....o....."],
	"jar": ["...ooooo...", "..ogggggo..", "...oxxxo...", "..oxwxxdo..", ".oxwxxxxdo.", ".oxwxxxxdo.", ".oxxxxxxdo.", ".oxxxxxddo.", "..ooooooo.."],
	"flask": ["....ooo....", "....ogo....", "....oxo....", "...oxxxo...", "..oxrrrxo..", ".oxrwrrrxo.", ".oxrrrrrdo.", ".oxrrrrddo.", "..ooooooo.."],
	"coat": ["..ooo.ooo..", ".oxxoooxxo.", "oxxxxoxxxdo", "oxoxxgxxodo", "oxoxxxxxodo", "ooooxgxdooo", "..oxxxxdo..", "..oxxgxdo..", ".oxxxxxddo.", ".ooooooooo."],
	"charm": ["..ooooooo..", ".og.....go.", ".o.......o.", ".og.....go.", "..og...go..", "...ogogo...", "...oxxxo...", "..oxwxxdo..", "..oxxxxdo..", "...oxddo...", "....ooo...."],
	"ability": ["....ooo....", "...oxxxo...", "..oxwwxxo..", ".oxwwxxxxo.", "oxwwxxxxxdo", "oxwxxxxxxdo", ".oxxxxxxdo.", "..oxxxxdo..", "...oxxdo...", "....ooo...."],
	"name": [".ooooooooo.", "ogwwwwwwwgo", ".owooowowo.", ".owwwwwwwo.", ".owoowooow.", ".owwwwwwwo.", ".owooooowo.", "ogwwwwwwwgo", ".ooooooooo."],
	"key": ["...ooo.....", "..ogggo....", ".ogoooggo..", ".ogo.oggooo", ".ogooogggwo", "..ogggooogo", "...ooo..ogo", ".........o."],
	"scroll": [".ooooooooo.", "oxxxxxxxxxo", "ooowwwwwooo", "..owrrrwo..", "..owwwwwo..", "..owrrwwo..", "ooowwwwwooo", "oxxxxxxxxxo", ".ooooooooo."],
}
