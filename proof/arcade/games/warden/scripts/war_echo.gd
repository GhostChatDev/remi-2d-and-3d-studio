class_name WarEcho
extends RefCounted
## The answer of the screen to what happens: one table from an event to sound, sparks, shake and light. Rules never call these themselves.

## event: sound, sparks, share of the sparks, shake
const ALL: Dictionary = {
	"swing": ["whoosh", "", 0.0, 0.0], "swing_heavy": ["war_heavy", "", 0.0, 0.0], "swing_foe": ["whoosh", "", 0.0, 0.0],
	"hit": ["slash", "spark", 1.0, 0.0], "blocked": ["block", "steel", 0.8, 0.1], "wound": ["", "wound", 1.0, 0.0],
	"parry": ["war_parry", "steel", 1.6, 0.35], "ready": ["war_ready", "", 0.0, 0.0], "dazed": ["", "steel", 0.5, 0.0], "guard_broken": ["war_break", "steel", 1.2, 0.3],
	"hurt": ["hurt", "spark", 0.7, 0.0], "die": ["ko", "ember", 1.0, 0.3], "fall": ["hit_heavy", "ember", 0.6, 0.12], "tired": ["war_tired", "", 0.0, 0.0],
	"roll": ["dash", "dust", 0.9, 0.0], "dodge": ["war_dodge", "", 0.0, 0.0], "jump": ["jump", "dust", 0.5, 0.0], "land": ["step", "dust", 0.8, 0.0], "climb": ["step", "dust", 0.4, 0.0],
	"step": ["step", "", 0.0, 0.0], "sail": ["war_sail", "", 0.0, 0.0], "sail_in": ["", "", 0.0, 0.0], "drink": ["war_drink", "", 0.0, 0.0], "heal": ["heal", "ember", 0.8, 0.0],
	"notice": ["warn", "", 0.0, 0.0], "warn": ["war_warn", "steel", 0.2, 0.0], "roar": ["war_roar", "ember", 2.0, 0.6], "leap": ["war_heavy", "dust", 1.0, 0.0], "vanish": ["war_vanish", "ember", 1.2, 0.0],
	"slam": ["blast", "dust", 2.4, 0.45], "bolt": ["war_bolt", "", 0.0, 0.0], "burst": ["hit_light", "ember", 0.7, 0.05], "send_back": ["war_parry", "steel", 1.0, 0.15], "wave": ["war_wave", "dust", 0.8, 0.1],
	"mark": ["war_mark", "", 0.0, 0.0], "bolt_down": ["war_strike", "steel", 1.6, 0.35],
	"found_ember": ["level_up", "ember", 3.0, 0.0], "found_shard": ["catch", "steel", 1.4, 0.0], "open": ["door", "dust", 2.0, 0.12], "bridge_down": ["blast", "dust", 3.0, 0.35], "plate": ["block", "dust", 1.0, 0.0],
	"lift": ["throw", "", 0.0, 0.0], "toss": ["whoosh", "", 0.0, 0.0], "smash": ["hit_mid", "dust", 1.6, 0.15], "break": ["war_crack", "dust", 1.4, 0.05], "drag": ["war_drag", "dust", 0.4, 0.0],
}


static func play(g: WarGame, what: String, at: Vector3, more: Dictionary) -> void:
	var e: Array = ALL.get(what, ["", "", 0.0, 0.0])
	if e[0] != "":
		SndBox.play("hit_heavy" if what == "hit" and more.get("heavy", false) else e[0], at if what not in ["hurt", "tired", "heal", "found_ember", "found_shard"] else null)
	if e[1] != "" and g.fx != null:
		g.fx.burst(e[1], at, more.get("way", Vector3.ZERO), e[2])
	g.camera.shake(float(e[3]) + float(more.get("shake", 0.0)))
	match what:
		"parry", "send_back": g.fx.shine(at, Color(0.8, 0.92, 1.0), 5.0, 14)
		"hit": g.fx.shine(at, Color(1.0, 0.82, 0.55), 2.4, 8)
		"bolt_down": g.fx.shine(at + Vector3(0, 1.5, 0), Color(0.7, 0.85, 1.0), 9.0, 16)
		"land":
			if more.hard:
				g.camera.shake(0.3)
				SndBox.play("hit_light", at)
