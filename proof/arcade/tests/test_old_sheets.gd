extends TestKit
## Sheets from before start, turn, skid, apex, land_hard and dash_end had names: asked for one, they show the picture that stands
## in for it (ActClips), and the heroes on them ask for none.


func run() -> void:
	var bad: Array[String] = []
	for path: String in ["res://games/blade/art/sael", "res://games/castle/art/hero"]:
		var art := SprSheet.open(path)
		for pair: Array in [["start", "run"], ["turn", "run"], ["skid", "run"], ["dash_end", "run"], ["apex", "fall"], ["land_hard", "land"], ["hurt", "hit_mid"]]:
			for t: float in [0.0, 0.4, 1.0]:
				if art.has(pair[0]) or art.region(pair[0], "loop", t) != art.region(pair[1], "loop", t) or art.pivot(pair[0], "loop", t) != art.pivot(pair[1], "loop", t):
					bad.append("%s %s" % [path, pair[0]])
	check(bad.is_empty(), "each new name shows the old picture %s" % [bad])
	var art := SprSheet.open("res://games/blade/art/sael")
	check(art.region("slash_99", "loop", 0.0) == art.region(art.clips.keys()[0], "loop", 0.0), "a name nobody knows still shows the first clip")
	for hero: ActHero in [BlaHero.new(), CasHero.new()]:
		check(hero.shows("run") and not ActClips.SHORT.keys().any(hero.shows), "%s asks for no picture that is not in the sheet" % hero.get_script().get_global_name())
		hero.free()
