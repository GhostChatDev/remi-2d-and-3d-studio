class_name BlaHero
extends ActHero
## Sael, the courier: ActHero with a slash that is held and let go, the three won skills, a long scarf and after-images.
## Rules on top of the kit: hold the attack button POWER steps for the great slash; "gale" once in the air until floor or wall;
## "rush" on the special button cuts through foes and shots; a jump out of a dash cut keeps the speed of the dash.

signal power_full
signal great_slash

var fx: BlaFx = null
var power: int = 0                   # steps the attack button has been held
var gale_left: bool = true
var rush_rest: int = 0
var wind: Vector2 = Vector2.ZERO     # what pushes her this step, px (set by the stage)
var lift: float = 0.0                # an updraft: the fastest rise it gives, px a step
var breeze: float = 0.0              # moves only the scarf
var scarf := BlaScarf.new()
var _loose: int = 0
var _wind_rest: float = 0.0


func _init() -> void:
	super()
	feel = BlaFeel.make()
	hp = feel.max_hp
	fall_damage = 3
	spike_damage = 3
	has_clip = sheet().has
	z_index = 5                      # before her foes: a foe that flashes white must not hide her blade


func place(at: Vector2) -> void:
	super(at)
	scarf.hang(position + Vector2(0, -26), facing)


## Thorns and molten iron throw her back to her last safe ground: one mistake costs once.
func take(hit: Dictionary) -> String:
	var result := super(hit)
	if result == "hit" and hp > 0 and hit.get("kind", "") == "spikes":
		vel = Vector2.ZERO
		if fx != null:
			fx.ring(middle(), 30.0, Color("#ff5a6c"), 14)
		place(_safe_place())
	return result


func _step() -> void:
	rush_rest = maxi(rush_rest - 1, 0)
	if on_floor or st in ["wall", "ladder"]:
		gale_left = true
	feel.specials["air_up"] = "gale" if gale_left else ""
	_count_power()
	_blown()
	var safe := safe_ground
	super()
	if safe_ground != safe and not ActWorld.fixed(Rect2i(box().position.x, box().end.y, size.x, 1)):
		safe_ground = safe            # a belt or a bridge of light may be gone when she comes back
	if fx != null and st != "dead" and steps % 3 == 0 and (st == "dash" or carry or (st == "attack" and attack.name in ["rush", "dash_cut", "anvil"])):
		fx.ghost(self)


func _count_power() -> void:
	_loose = maxi(_loose - 1, 0)
	if held & ActInput.ATTACK and st != "dead":
		power += 1
		if power == BlaFeel.POWER:
			power_full.emit()
		return
	if power >= BlaFeel.POWER:
		_loose = 14
	power = 0


## Wind of the stage: a push along the ground and a lift in a shaft of air. Walls still stop her.
func _blown() -> void:
	if wind.x != 0.0 and st != "dead":
		_wind_rest += wind.x
		var n := roundi(_wind_rest)
		_wind_rest -= n
		pushed(Vector2i(n, 0))
	if lift > 0.0 and not on_floor and st in ["air", "attack", "wall"] and (attack == null or attack.slam <= 0.0):
		vel.y = maxf(vel.y - 0.62, -lift)
		_cut = false
		gale_left = true
		air_dashes = feel.air_dashes


func _try_actions() -> void:
	if st == "dead":
		return
	if feel.has("rush") and rush_rest <= 0 and buf[ActInput.SPECIAL] > 0 and (st in ["stand", "crouch", "air", "dash", "wall"] or (st == "attack" and attack.allows("rush", t, connected))):
		_start_rush()
	elif _loose > 0 and (st in ["stand", "crouch", "air", "dash", "wall"] or (st == "attack" and attack.name != "great" and t >= attack.startup + attack.active)):
		_loose = 0
		start_attack("great")
		great_slash.emit()
	super()


func _start_rush() -> void:
	press(ActInput.SPECIAL)
	start_attack("rush")
	rush_rest = BlaFeel.RUSH_REST
	hurt.safe = maxi(hurt.safe, attack.startup + attack.active + 3)


func jump(height: float, kind: String) -> void:
	var fast := st == "attack" and attack.name in ["dash_cut", "rush"]
	super(height, "dash" if fast else kind)
	if fast:
		carry = true
		vel.x = facing * feel.dash_speed


func start_attack(attack_name: String) -> void:
	super(attack_name)
	if attack_name == "gale":
		gale_left = false
		_cut = false                 # letting go of the jump must not cut this rise
	if fx != null:
		fx.slash(self, attack_name)


func _attack() -> void:
	if attack.name == "rush":
		vel = Vector2(facing * (6.0 if t >= attack.startup and t < attack.startup + attack.active else 0.4), 0.0)
		move(vel)
		if attack.is_active(t):
			_hit_with(attack.box_at(t, position, facing))
		if st == "attack" and t >= attack.length() - 1:
			go("stand" if on_floor else "air")
		return
	if attack.name == "great" and t == attack.startup and ActShots.current != null:
		ActShots.current.fire(ActBox.HERO, position + Vector2(facing * 18, -20), Vector2(facing * 6.5, 0),
			{"damage": 3, "weight": "mid", "size": 26, "pierce": true, "life": 26, "clip": "crescent", "owner": null, "launch": 2.4})
	super()


func _slam_down() -> void:
	super()
	if fx != null:
		fx.crater(position)


func show_picture() -> void:
	_swing_scarf()
	super()


func _swing_scarf() -> void:
	var neck := position + Vector2(-facing * 2, -roundi(size.y * 0.98))
	if st in ["dash", "roll"] or (attack != null and attack.name == "rush"):
		neck += Vector2(facing * 6, 6)
	elif st == "dead":
		neck = position + Vector2(-facing * 10, -6)
	scarf.step(neck, facing, steps, wind.x * 0.3 + breeze, lift, position.y if on_floor else INF)


static func sheet() -> SprSheet:
	return SprSheet.open("res://games/blade/art/sael")


## The frame she shows now: [clip, phase, t, looks left].
func frame() -> Array:
	var s := state()
	var clip: String = s.clip
	var phase: String = s.phase
	var part: float = s.t
	var left := facing < 0
	if clip.begins_with("aim"):
		clip = "shoot"
		phase = "active"
	elif st == "wall":
		left = facing > 0
	if attack != null and st == "attack":
		match attack.name:
			"gale":
				if phase == "active" and t / 3 % 2 == 1:
					left = not left
			"anvil":
				if phase == "active":
					part = 0.99
			"rush":
				phase = "active"
				part = 0.6
	elif power >= BlaFeel.POWER and clip == "idle":
		clip = "guard_idle"
	return [clip, phase, part, left]


func draw_shape() -> void:
	scarf.draw(self, position, power >= BlaFeel.POWER)
	var f := frame()
	if _flash > 0:
		fx.white(sheet()).draw(self, f[0], f[1], f[2], Vector2.ZERO, f[3])
		return
	var tint := Color.WHITE
	if power >= BlaFeel.POWER and power / 3 % 2 == 0:
		tint = Color(1.5, 1.35, 1.0)
	sheet().draw(self, f[0], f[1], f[2], Vector2.ZERO, f[3], tint)
	if power > 12 and power < BlaFeel.POWER:         # sparks run to the blade
		for i in 3:
			var a := power * 0.35 + TAU * i / 3.0
			var r := 20.0 * (1.0 - float(power) / BlaFeel.POWER) + 6.0
			draw_rect(Rect2((Vector2(0, -18) + Vector2.from_angle(a) * r).round(), Vector2(2, 2)), BlaFx.GOLD)

