class_name CmbAnswers
extends RefCounted
## The great answers of a hero with a CmbGuard: he steps onto the weapon of a thrust, kicks off the head of the one who sweeps, ends with one stroke a foe
## that has lost its balance, and gets up again once where he fell. CmbGuard owns one and asks it; its numbers are the "final", "step_in", "fallen" of the guard.

var hero: CmbHero
var g: CmbGuard:
	get:
		return hero.guard
var goal: CmbFoe = null                # of the final stroke


func _init(of: CmbHero) -> void:
	hero = of


## A thrust: he rolls or steps into it and stands on the weapon.
func steps_in(hit: Dictionary) -> bool:
	if hero.st != "roll" or hero.dash_dir != -int(hit.get("dir", 0)) or hero.t > int(g.n.step_in):
		return false
	var from: Variant = hit.get("from")
	hero.go("stand_on")
	hero.facing = -int(hit.dir)
	hero.vel = Vector2.ZERO
	g.at = hero.position + Vector2(hero.facing * 0.2, -0.06) * hero.feel.size.y
	hero.hurt.safe = maxi(hero.hurt.safe, 14)
	ActStep.freeze(int(g.n.last_freeze))
	ActJuice.push(Vector2(0, 1.6))
	if is_instance_valid(from) and from is CmbFoe:
		(from as CmbFoe).was_answered("thrust")
		hero.answered.emit("thrust", from, g.at)
	return true


## A sweep: over it, and off the head of the one who swept.
func kicks_head() -> bool:
	if hero.on_floor or hero.st not in ["air", "guard", "repel"]:
		return false
	for f: CmbFoe in CmbFoe.all:
		var way := f.position - hero.position
		if f.duel == null or not f.duel.sweeps() or absf(way.x) > 1.25 * hero.feel.size.y or way.y < 0.0:
			continue
		g.at = f.position - Vector2(0, f.size.y)
		hero.facing = signi(roundi(signf(way.x))) if absf(way.x) > 2.0 else hero.facing
		hero.jump(hero.feel.air_jump_height * 0.62, "head")
		hero.vel.x = -hero.facing * hero.feel.run_speed * 0.25
		hero.air_again()
		g.kick_left = 14
		ActStep.freeze(int(g.n.freeze))
		ActJuice.push(Vector2(0, 1.4))
		f.was_answered("sweep")
		hero.answered.emit("sweep", f, g.at)
		return true
	return false


## One stroke at a foe that has lost its balance.
func ends() -> bool:
	if not (hero.st in ["stand", "crouch", "air", "guard", "repel", "guard_hit", "stand_on"] or hero.st == "attack" and hero.attack.slam <= 0.0 and not hero.attack.is_active(hero.t) or hero.st == "roll" and hero.t > 8 and hero.can_stand()):
		return false
	var h := float(hero.feel.size.y)
	var best := float(g.n.final.reach) * h
	goal = null
	for f: CmbFoe in CmbFoe.all:
		var far := absf(f.position.x - hero.position.x)
		if f.is_open() and far < best and absf(f.position.y - hero.position.y) < h:
			best = far
			goal = f
	if goal == null:
		return false
	hero.press(ActInput.ATTACK)
	hero.forgets()
	hero.go("final_stroke")
	if absf(goal.position.x - hero.position.x) > 1.0:
		hero.facing = signi(roundi(signf(goal.position.x - hero.position.x)))
	hero.hurt.safe = int(g.n.final.long) + 10
	goal.waits_for_the_end(int(g.n.final.contact) + 6)
	hero.camera_wish.emit("final_stroke", (hero.middle() + goal.middle()) * 0.5, int(g.n.final.long) + int(g.n.final.freeze))
	return true


func final() -> void:
	var contact := int(g.n.final.contact)
	var there := is_instance_valid(goal) and goal.st != "dead"
	hero.vel = Vector2.ZERO
	if there and hero.t < contact:
		var place := goal.position.x - hero.facing * (float(g.n.final.stands) * hero.feel.size.y + goal.size.x * 0.25)
		hero.vel = Vector2((place - hero.position.x) / (contact - hero.t), clampf((goal.position.y - hero.position.y) / (contact - hero.t), -20.0, 40.0))
	hero.move(hero.vel)
	if there and hero.t == contact:
		g.at = goal.middle()
		g.balance.mend()
		ActStep.freeze(int(g.n.final.freeze))
		ActStep.slow(int(g.n.final.freeze) + int(g.n.final.slow), 0.5)
		ActJuice.push(Vector2(hero.facing * 3.0, 0.0))
		ActJuice.shake(0.5)
		hero.final_stroke.emit(goal)
		goal.ended_by(hero)
	if hero.t >= int(g.n.final.long):
		g.over()


## He is down. Mote wakes him, if she still can.
func wakes_him(hit: Dictionary) -> bool:
	return g.wakes > 0 and hero.hp > 0 and hit.get("kind", "") != "spikes" and int(hit.get("damage", 1)) >= hero.hp


func falls() -> void:
	g.wakes -= 1
	hero.go("fallen")
	hero.vel = Vector2.ZERO
	hero.hurt.safe = int(g.n.fallen) + 90
	hero.fell.emit()
