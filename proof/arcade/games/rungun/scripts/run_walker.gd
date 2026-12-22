class_name RunWalker
extends ActBody
## A drum on two legs. Jump on it from above to ride. It walks, jumps, fires its horn in all ways and throws big balls;
## it takes some hits in place of its rider, then it falls to pieces and throws the rider out.
## Down and jump together: get out.

signal boarded(hero: RunHero)
signal lost

const RUN: float = 2.0
const JUMP: float = 5.4
const PULL: float = 0.24
const HP: int = 4
const HIP: Vector2 = Vector2(0, -26)      # px from the feet, of the drum's middle low edge
const THIGH: float = 17.0
const SHIN: float = 16.0

var rider: RunHero = null
var hp: int = HP
var hurt: ActBox
var t: int = 0
var deg: float = 0.0
var wait: int = 0
var ball_wait: int = 0
var walked: float = 0.0
var shown: int = 0
var land: int = 0


static func put(into: Node, feet: Vector2) -> RunWalker:
	var w := RunWalker.new()
	w.size = Vector2i(30, 48)
	w.z_index = 4                          # behind the people: nobody can hide behind the drum
	into.add_child(w)
	w.place(feet)
	return w


func _init() -> void:
	super()
	hurt = ActBox.make(self, ActBox.HERO, take, Vector2i(3, 3))
	hurt.on = false
	add_child(hurt)


func take(hit: Dictionary) -> String:
	if rider == null or hp <= 0:
		return "miss"
	hp -= 1
	shown = 8
	hurt.safe = 50
	SndBox.play("run_clank", position)
	ActJuice.shake(0.4)
	if hp <= 0:
		_burst()
	elif hp == 1:
		RunFx.say(rider, "OH NO!", 50, 70)
	return "hit"


func _burst() -> void:
	var who := rider
	rider = null
	RunFx.chain(Rect2(box()), 4, 4, 1)
	RunFx.scrap(middle(), ["bit_red", "bit_brass", "bit_steel", "wheel"], 22, 4.4)
	if is_instance_valid(who):
		who.position = position - Vector2(0, 26)
		who.get_out(4.6, 100)
	lost.emit()
	queue_free()


func _physics_process(_delta: float) -> void:
	if not ActStep.running():
		return
	t += 1
	wait = maxi(wait - 1, 0)
	ball_wait = maxi(ball_wait - 1, 0)
	shown = maxi(shown - 1, 0)
	land = maxi(land - 1, 0)
	if rider != null and (not is_instance_valid(rider) or rider.st != "ride"):
		rider = null
	hurt.on = rider != null
	if rider == null:
		vel.x = 0.0
		_look_for_rider()
	else:
		_drive()
	vel.y = minf(vel.y + PULL, 5.5)
	var down := vel.y
	var x := position.x
	move(vel)
	if on_floor and down > 1.0:
		land = 8
		RunFx.dust(position)
		SndBox.play("run_stomp", position)
	if on_floor:
		var before := walked
		walked += absf(position.x - x)
		if int(before / 22.0) != int(walked / 22.0):
			SndBox.play("run_stomp", position, 0.1)
			RunFx.dust(position)
	if rider != null:
		rider.position = position
		rider.facing = facing
	if position.y > ActWorld.bottom() + 60:
		if rider != null:
			rider.get_out(0.0, 0)
		queue_free()
	queue_redraw()


func _look_for_rider() -> void:
	for a in ActWorld.actors:
		var h := a as RunHero
		if h != null and h.st == "air" and h.vel.y > 0.0 and not h.chute and absf(h.position.x - position.x) < 18 and absf(h.position.y - (position.y - 40)) < 14:
			rider = h
			facing = h.facing
			h.get_in(self)
			hurt.safe = 30
			SndBox.play("run_gun_up", position)
			RunFx.say(h, "ONE, TWO!", 50, 74)
			boarded.emit(h)
			return


func _drive() -> void:
	var stick := rider.stick
	if stick.x != 0:
		facing = stick.x
	var view := ActWorld.view()
	vel.x = stick.x * RUN
	if view.size.x < 1000 and ((position.x < view.position.x + 18 and stick.x < 0) or (position.x > view.end.x - 18 and stick.x > 0)):
		vel.x = 0.0
	var wanted := 0.0
	if stick.y != 0:
		wanted = (45.0 if stick.x != 0 else 90.0) * -stick.y
	deg = move_toward(deg, maxf(wanted, -45.0), 12.0)
	if rider.press(ActInput.JUMP):
		if rider.held & ActInput.DOWN:
			var h := rider
			rider = null
			h.position = position - Vector2(0, 24)
			h.get_out(3.6, 30)
			return
		if on_floor:
			vel.y = -JUMP
			on_floor = false
			SndBox.play("run_jump", position)
	if rider.held & ActInput.SHOOT and wait <= 0:
		wait = 5
		var way := way()
		RunShots.here().fire(ActBox.HERO, mouth(), way.rotated(sin(t * 1.9) * 0.05) * 7.5, {"speed": 7.5, "damage": 2, "size": 8, "art": "pellet", "owner": self, "trim": 0})
		RunFx.show_at("flash_w" if t % 2 else "spark", mouth(), facing < 0)
		SndBox.play("run_horn", position, 0.05)
	if rider.press(ActInput.SPECIAL) and ball_wait <= 0:
		ball_wait = 40
		RunBomb.throw(get_parent(), mouth(), way() * 4.4 + Vector2(0, -1.6), {"team": ActBox.HERO, "owner_body": self, "art": "ball", "hops": 0, "radius": 38.0, "damage": 12, "size": Vector2i(10, 10)})
		SndBox.play("run_cannon", position)
		ActJuice.push(-way() * 3.0)


func way() -> Vector2:
	var v := Vector2.RIGHT.rotated(deg_to_rad(-deg))
	return Vector2(v.x * facing, v.y)


func _shoulder() -> Vector2:
	return Vector2(facing * 14, -44 + land / 2)


func mouth() -> Vector2:
	return position + _shoulder() + way() * 32.0


## Two bones from the hip to the foot; the knee looks forward.
static func knee(hip: Vector2, foot: Vector2, a: float, b: float, side: float) -> Vector2:
	var d := foot - hip
	var long := clampf(d.length(), 1.0, a + b - 0.5)
	var bend := acos(clampf((a * a + long * long - b * b) / (2.0 * a * long), -1.0, 1.0))
	return hip + d.normalized().rotated(-bend * side) * a


func _foot(which: int) -> Vector2:
	if not on_floor:
		return Vector2(facing * (6 - which * 14), -4 + which * 3)
	if absf(vel.x) < 0.1:
		return Vector2(facing * (9 - which * 18), 0)
	var p := fposmod(walked / 44.0 + which * 0.5, 1.0)
	return Vector2(facing * (15.0 - p * 60.0 if p < 0.5 else -15.0 + (p - 0.5) * 60.0), 0.0 if p < 0.5 else -sin((p - 0.5) * TAU) * 9.0)


func _leg(which: int, bob: float, tint: Color) -> void:
	var hip := HIP + Vector2(facing * (3 - which * 6), bob)
	var foot := _foot(which) - Vector2(0, 7)
	var k := knee(hip, foot, THIGH, SHIN, facing)
	RunArt.draw(self, "walker_thigh", 0, hip, false, (k - hip).angle() - PI / 2.0, tint)
	RunArt.draw(self, "walker_shin", 0, k, false, (foot - k).angle() - PI / 2.0, tint)
	RunArt.draw(self, "walker_foot", 0, foot + Vector2(0, 7), facing < 0, 0.0, tint)


func _draw() -> void:
	var bob := absf(sin(walked / 44.0 * TAU)) * 2.0 if rider != null else 3.0 + sin(t * 0.06)
	bob += land * 0.6
	var tint := RunArt.WHITE_HOT if shown > 5 else Color.WHITE
	_leg(1, bob, tint.darkened(0.35))
	if rider != null:
		RunArt.person(self, "hero%d_x" % (rider.who + 1), "hang" if not on_floor else "salute" if t % 400 < 30 else "win", "loop", 0.1 if on_floor else 0.5, Vector2(-facing * 3, -30 + bob), facing < 0)
	RunArt.draw(self, "walker%d" % int(hp <= 2), 0, HIP + Vector2(0, bob + 2), facing < 0, 0.0, tint)
	_leg(0, bob, tint)
	RunArt.along(self, "walker_horn", 0, _shoulder() + Vector2(-way() * (2.0 if wait > 2 else 0.0)), way(), tint)
	if rider == null and t % 60 < 44:
		RunArt.draw(self, "arrow", 0, Vector2(0, -88 + absf(sin(t * 0.1)) * 6), false, PI / 2.0)
	if hp <= 2 and t % 9 == 0:
		RunFx.puff(position + Vector2(0, -50))
