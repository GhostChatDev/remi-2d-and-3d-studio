class_name PntFrogSkin
extends PntSkin
## Remi over a hero or anybody else:  PntSkin.wear(hero, "res://art/remi")  gives this skin by itself when the figure is a frog. All words of PntSkin are true here too.
##   skin.mood = "frightened"          his faces: PntFrogBody.MOODS

signal slapped(side: String, at: Vector2)       # a foot comes down in his run: "l" or "r", px of the world. For a painted puff

const HIS_NEAR: float = 2.6                    # body heights: a foe so near makes him take his guard
const HIS_WATCH: int = 45                      # steps he keeps it when the foe is gone
const HIS_CIRCLE: Vector2 = Vector2(0.98, 0.095)           # the circle that his compass draws on the ground, half its width and height, body heights
const HIS_BEGINS: float = 0.30                 # the part of a swing after which its line is drawn
const HIS_CLEAN: int = 14                      # how often the way of the point is evened out
const HIS_TRAIL: float = 165.0                 # degrees of the circle that are fresh


## His compass draws its own circle; the bands of wind of the others are not his.
class NoStorm extends PntStorm:
	func step(_spins: bool, _high: float, _way: float) -> void:
		pass


func _dress() -> void:
	storm = NoStorm.new()
	add_child(storm)
	under = PntFrogStroke.new()
	add_child(under)
	body = PntFrogBody.new()
	body.fine = true
	body.dress(fig, tall)
	add_child(body)
	over = PntFrogStroke.new()
	add_child(over)
	moves = PntFrogMoves.new(fig)
	_feet_hold = Feet.new()
	(moves as PntFrogMoves).solve = body.solve as PntFrogSolve
	_second = PntFrogSolve.new(fig)
	pictures = PntPictures.of(fig.folder, tall)
	if pictures != null:
		add_child(pictures)
	for item: CanvasItem in [self] + find_children("*", "CanvasItem", true, false):
		_paints.append([item, item.material])
	strides = {"run": moves.stride() * tall, "walk": PntMoves.WALK_STRIDE * tall, "walk_f": PntMoves.WALK_STRIDE * tall}
	var c: Array = fig.marks.blade.colours
	for s: PntSmear in [under, over]:
		s.colours = [Color(c[0]), Color(c[1]), Color(c[2])]


var _left_at: float = 0.0


func show_state(state: Dictionary) -> void:
	if _on_floor():
		_left_at = _who.position.y
	var m := moves as PntFrogMoves
	m.risen = maxf(_left_at - _who.position.y, 0.0) / tall
	if ActStep.running():
		var here := _who.position / tall
		m.went = (here.x - _was_at.x) * float(state.get("facing", 1)) if absf(here.x - _was_at.x) < 0.5 else 0.0
		m.high = -here.y
		_was_at = here
		if _on_floor() and _foe_near():
			m.wary = maxi(m.wary, HIS_WATCH)
	super(state)
	if ActStep.running() and m.clip in ["run", "idle"] and m.run.landed != "":
		slapped.emit(m.run.landed, look_points().get("foot_" + m.run.landed, _feet()))


var _was_at: Vector2 = Vector2.INF


## A foe who lives is near enough that he takes his guard.
func _foe_near() -> bool:
	for b in ActBox.all:
		if b.team != ActBox.HERO and b.team != ActBox.NEUTRAL and is_instance_valid(b.body) and b.body != _who and b.body.position.distance_to(_who.position) < tall * HIS_NEAR:
			return true
	return false


## His run and his brake keep his feet where they stand by themselves (PntFrogRun).
class Feet extends PntFeet:
	func start(_p: PackedFloat32Array, _feet: Vector2, _facing: float, _running: bool) -> void:
		_at.fill(Vector2.INF)
		_t.fill(0)


## The end that strikes, bent as it is: [inner end, end] in px of this node, and how near it is.
func _blade_of(s: PntSolve) -> Array:
	var m: Dictionary = fig.marks.blade
	var w: int = fig.id.weapon
	var from: float = m.from
	var to := (s as PntFrogSolve).point()
	if moves.blow in PntFrogBlow.ERASER:
		from = fig.weapon_ends().x + 0.30
		to = s.spot[w] + s.turn[w] * Vector3(0, fig.weapon_ends().x * s.size[w], 0)
	var base := s.spot[w] + s.turn[w] * Vector3(0, from * s.size[w], 0)
	var k := Vector2(tall * body.facing, tall)
	return [PntSolve.seen(base) * k, PntSolve.seen(to) * k, (base.z + to.z) * 0.5]


func _smears(how: Dictionary) -> void:
	var m := moves as PntFrogMoves
	if m.ring < 0.0:
		if m.smear > 1.0 or m.smear > HIS_BEGINS:     # the first bit of a line would stand there alone
			super(how)
		return
	# the compass draws: a circle on the ground, and a ribbon of colour after his feet
	var ground := []
	var air := []
	var feet := (body.solve.place("toes_l") + body.solve.place("toes_r")) * 0.5
	var far := Vector2(feet.x, feet.z).length()
	var round_ := rad_to_deg(atan2(-feet.z, feet.x))
	var long := minf(HIS_TRAIL, m.ring + 20.0)
	for i in 25:
		var a := deg_to_rad(round_ - long * (1.0 - i / 24.0))
		var z := -sin(a) * 0.6
		var on := Vector2(cos(a) * HIS_CIRCLE.x * body.facing, -sin(a) * HIS_CIRCLE.y - 0.012) * tall
		ground.append([on, on, z])
		air.append([Vector2.ZERO, PntSolve.seen(Vector3(cos(a) * far, feet.y - 0.03, -sin(a) * far)) * Vector2(tall * body.facing, tall), -sin(a) * far])
	_line_round(ground, 0.13 * tall, false)
	_line_round(air, 0.150 * tall, true)


## His hands slip along the shaft while it swings, so its point does not go round evenly. A hand that draws makes one clean bow of it: how far the point is from him changes
## slowly, it never goes back, and both ends stay where they are.
func _path(from: float, n: int, flat: bool = false) -> Array:
	var out := super(from, n, flat)
	var mid := PntSolve.seen(body.solve.place("chest")) * Vector2(body.facing, 1) * tall
	var far := PackedFloat32Array()
	var at := PackedFloat32Array()
	for i in n:
		var d: Vector2 = out[i][1] - mid
		far.append(d.length())
		at.append(d.angle() if i == 0 else at[i - 1] + angle_difference(at[i - 1], d.angle()))
	var close := INF
	for i in n - 1:
		close = minf(close, Geometry2D.get_closest_point_to_segment(mid, out[i][1], out[i + 1][1]).distance_to(mid))
	if close < 0.45 * maxf(far[0], far[n - 1]):       # a thrust goes past him and is a straight line already
		return out
	var way := signf(at[n - 1] - at[0])
	for i in range(n - 2, -1, -1):              # at the very start it still draws back: that is no part of the line
		if (at[i + 1] - at[i]) * way < 0.0:
			at[i] = at[i + 1]
			far[i] = far[i + 1]
			out[i][0] = out[i + 1][0]
	for pass_ in HIS_CLEAN:
		var was := far.duplicate()
		var were := at.duplicate()
		for i in range(1, n - 1):
			far[i] = (was[i - 1] + was[i] * 2.0 + was[i + 1]) * 0.25
			if pass_ < 3:
				at[i] = (were[i - 1] + were[i] * 2.0 + were[i + 1]) * 0.25
	for i in n:
		out[i][1] = mid + Vector2.from_angle(at[i]) * far[i]
	return out


## A stroke that goes round him: what lies behind is drawn under him.
func _line_round(way: Array, wide: float, second: bool) -> void:
	var n := way.size()
	for on: PntSmear in [over, under]:
		var part: Array = []
		var first := n
		var last := 0
		for i in n:
			var near: float = way[i][2]
			if near >= -0.03 and not second if on == over else near <= 0.03 or second:       # the ribbon goes behind him all the way, else it would cross his face
				var b: float = wide * (0.25 + 0.75 * smoothstep(0.0, 0.6, i / float(n - 1))) * (1.0 + 0.4 * clampf(near, -0.7, 1.0))
				part.append([way[i][1] - Vector2(0, b * 0.8), way[i][1] + Vector2(0, b * 0.2)])
				first = mini(first, i)
				last = i
		on.stroke(part, wide, 0.4 if on == under else 0.0, 0, false, 3 if second else 2, INF, Vector2(first, last) / float(n - 1))


func look_points() -> Dictionary:
	var out := super()
	var there := {"hand": "hand_r", "hand_far": "hand_l", "foot_l": "toes_l", "foot_r": "toes_r", "knee_l": "shin_l", "knee_r": "shin_r"}
	for word: String in there:
		out[word] = out.feet + PntSolve.seen(body.solve.place(there[word])) * tall * Vector2(body.facing, 1)
	return out
