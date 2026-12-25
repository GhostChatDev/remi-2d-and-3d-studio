class_name WaterSwell
extends RefCounted
## One swell of clear water that runs over the ground: thin and light on top, deeper it is hardly there; foam on the crest, ripples in it. Remi's living map and Nerin's wave are made of it.
##   WaterSwell.paint(pack, {"at": front, "way": 1.0, "tall": 240.0, "high": 1.15, "long": 7.5, "age": t, "y": floor of who sent it, "tone": Callable}, large, fade, phase)

const MANY: int = 44


static func paint(pack: ActBatch, o: Dictionary, large: float, fade: float, phase: float) -> void:
	var way: float = o.way
	var tall: float = o.tall
	var tone: Callable = o.tone
	var at: Vector2 = o.at
	var many: int = o.get("many", MANY)
	var own: Color = o.get("colour", Color(0.78, 0.88, 0.92))
	var tops := PackedVector2Array()
	var lows := PackedVector2Array()
	for i in many:
		var v := 1.0 - pow(1.0 - i / (many - 1.0), 2.2)           # close together where the front bends
		var back := (1.0 - v) * float(o.long)                     # body heights behind the front
		var x := at.x - way * back * tall
		var low := RemiSkill.floor_under(Vector2(x, o.y))
		var crest := exp(-pow((back - 0.55) / 0.50, 2.0)) + 0.34 * exp(-pow((back - 1.9) / 0.9, 2.0))          # one great wave, a lower one after it
		var high := tall * large * (float(o.high) * 0.86 * crest + 0.24 * float(o.get("deep", 1.0)) * smoothstep(0.0, 0.5, back) * smoothstep(0.0, 1.0, (float(o.long) - back) * 1.4) + 0.030 * sin(back * 7.0 + float(o.age) * 0.30 + phase))
		tops.append(Vector2(x + way * 0.26 * tall * crest * smoothstep(1.3, 0.2, back), low - high))
		lows.append(Vector2(x, low + 8.0))
	var last := PackedVector2Array(tops)
	for band: Array in [[0.14, 0.72], [0.42, 0.46], [1.0, 0.30]]:
		for i in many - 1:
			pack.poly(PackedVector2Array([tops[i].lerp(lows[i], band[0]), last[i], last[i + 1], tops[i + 1].lerp(lows[i + 1], band[0])]), tone.call(Color(own, float(band[1]) * fade)))
		for i in many:
			last[i] = tops[i].lerp(lows[i], band[0])
	for i in many - 1:
		var near := smoothstep(0.3, 0.9, i / float(many - 1))
		pack.line(tops[i], tops[i + 1], tone.call(Color(1, 1, 1, (0.55 + 0.45 * near) * fade)), tall * (0.008 + 0.020 * near))
		if i % 7 != 3:                                            # ripples: broken lines that follow its shape
			pack.line(tops[i].lerp(lows[i], 0.30), tops[i + 1].lerp(lows[i + 1], 0.30), tone.call(Color(1, 1, 1, 0.26 * fade)), tall * 0.007)
		if (i + 3) % 5 > 1:
			pack.line(tops[i].lerp(lows[i], 0.55), tops[i + 1].lerp(lows[i + 1], 0.55), tone.call(Color(0.35, 0.48, 0.56, 0.18 * fade)), tall * 0.008)
		if near > 0.35:                                          # foam
			var k := i * 1.7 + phase
			pack.round(tops[i] + Vector2(sin(k * 3.1) * 7.0, 5.0 + 7.0 * absf(sin(k * 2.3 + float(o.age) * 0.2))), tall * (0.014 + 0.016 * absf(sin(k * 5.0))), tone.call(Color(1, 1, 1, 0.55 * near * fade)))
