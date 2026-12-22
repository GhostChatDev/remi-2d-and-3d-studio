class_name StrLessons
extends RefCounted
## The guided lessons: eleven short tasks with Suna against Bram, and what Bram does in each of them.

const WHO: Array[String] = ["suna", "bram"]


static func tasks() -> Array[Dictionary]:
	var S := FightBody.State
	return [
		{"title": "WALK AND DASH", "text": "Left and right walk. Tap twice toward Bram to dash, twice away to jump back.", "gap": 2400, "dummy": "stand",
			"need": [{"text": "Dash", "cmd": "66", "state": S.DASH, "times": 2}, {"text": "Jump back", "cmd": "44", "state": S.BACKDASH, "times": 1}]},
		{"title": "LIGHT AND HEAVY", "text": "Light blows are fast, heavy ones hurt. Go close and try both.", "gap": 1300, "dummy": "stand",
			"need": [{"text": "Light punch", "cmd": "LP", "event": "hit", "moves": ["light_punch"], "times": 2}, {"text": "Heavy punch", "cmd": "RP", "event": "hit", "moves": ["heavy_punch"], "times": 2}]},
		{"title": "GUARD", "text": "Hold away from Bram, and his mallet does you no harm.", "gap": 1000, "dummy": "strike",
			"need": [{"text": "Guard", "cmd": "4", "event": "block", "by": 1, "times": 3}]},
		{"title": "GUARD LOW", "text": "His sweep goes under a standing guard. Hold down and away.", "gap": 1000, "dummy": "sweep",
			"need": [{"text": "Guard low", "cmd": "1", "event": "block", "by": 1, "times": 3}]},
		{"title": "THE FIRST MOTION", "text": "Roll the stick down, down-forward, forward and press a punch: a gust of paper.", "gap": 2600, "dummy": "stand", "show": ["shot_light"],
			"need": [{"text": "Paper Gust", "cmd": "236+LP", "event": "shot", "times": 3}]},
		{"title": "AGAINST A JUMP", "text": "Whoever jumps cannot guard. Forward, down, down-forward and a punch when he comes down.", "gap": 1700, "dummy": "jump", "show": ["rise_heavy"], "show_wait": 101,
			"need": [{"text": "Hit him in the air", "cmd": "623+RP", "event": "hit", "moves": ["rise_light", "rise_heavy", "crouch_heavy_punch"], "in_air": true, "times": 2}]},
		{"title": "THE CANCEL", "text": "While a heavy punch touches, everything stands still. Draw the motion in that moment.", "gap": 700, "dummy": "stand", "show": ["heavy_punch", "shot_heavy"], "chain": true,
			"need": [{"text": "Heavy punch", "cmd": "RP", "move": "heavy_punch"}, {"text": "Paper Gale", "cmd": "236+RP", "move": "shot_heavy"}]},
		{"title": "THROW", "text": "Bram guards everything. Go close and press both light buttons together.", "gap": 900, "dummy": "guard", "show": ["throw"],
			"need": [{"text": "Throw", "cmd": "LP+LK", "event": "throw", "times": 2}]},
		{"title": "BREAK A THROW", "text": "Now he comes to throw you. The same two buttons, as soon as he grabs, free you.", "gap": 1300, "dummy": "throw",
			"need": [{"text": "Break it", "cmd": "LP+LK", "event": "tech", "times": 2}]},
		{"title": "THE LANTERN", "text": "Heavy punch and heavy kick light it. Every touch sets a mark; the same again spends them all.", "gap": 700, "dummy": "stand",
			"need": [{"text": "Light it", "cmd": "RP+RK", "event": "glow", "times": 1}, {"text": "Set marks", "cmd": "LP", "event": "mark", "times": 2}, {"text": "Snuff out", "cmd": "RP+RK", "event": "hit", "moves": ["snuff"], "times": 1}]},
		{"title": "THE SUPER", "text": "Heavy punch, then two quarter circles and a heavy punch. It costs half the meter.", "gap": 700, "dummy": "stand", "show": ["heavy_punch", "super"], "chain": true,
			"need": [{"text": "Heavy punch", "cmd": "RP", "move": "heavy_punch"}, {"text": "Sky Full of Kites", "cmd": "236236+RP", "move": "super"}]}]


## The buttons of the dummy in this step. `t` counts the steps since the task began.
static func dummy(kind: String, sim: FightSim, t: int) -> int:
	var b := sim.fighters[1]
	var right := sim.flip == 1
	var gap := absi(sim.fighters[0].x - b.x)
	match kind:
		"guard":
			return FightInput.bits_for(4, 0, right)
		"strike", "sweep":
			if gap > 1080 and b.is_free():
				return FightInput.bits_for(6, 0, right)
			if t % 80 == 60:
				return FightInput.bits_for(5, FightInput.RP, right) if kind == "strike" else FightInput.bits_for(2, FightInput.RK, right)
			return FightInput.bits_for(2, 0, right) if kind == "sweep" and t % 80 > 48 else 0
		"throw":
			if t < 50 or not b.is_free():
				return 0
			if gap > 640:
				return FightInput.bits_for(6, 0, right)
			return FightInput.LP | FightInput.LK if t % 40 == 0 else 0
		"jump":
			if b.state == FightBody.State.AIR:
				return FightInput.RK if b.vy < 0 and b.y < 1300 else 0
			if not b.is_free():
				return 0
			if gap < 1550 and absi(b.x) < sim.rules.half_x - 100:
				return FightInput.bits_for(4, 0, right)
			if gap > 2100:
				return FightInput.bits_for(6, 0, right)
			return FightInput.bits_for(9, 0, right) if t % 90 > 82 or b.state == FightBody.State.PREJUMP else 0
	return 0
