import re
def ed(p,ch):
    t=open(p).read()
    for a,b in ch:
        assert t.count(a)==1,(p,t.count(a),a[:110]); t=t.replace(a,b)
    open(p,'w').write(t)
ed('game/data.gd',[('const PICTURE: Vector2i = Vector2i(320, 180)        #','const PICTURE: Vector2i = Vector2i(256, 144)        # so near that both fill half its height;')])
t=open('game/steps.gd').read()
def pose(line):
    global t
    k=re.match(r'"(\w+)"',line).group(1); n=re.compile(r'^\t"%s": .*$'%k,re.M); assert len(n.findall(t))==1,k
    t=n.sub(lambda m:'\t'+line,t)
pose('"r3_wind": {"from": "r2_end", "hip": [0.04, -0.80], "lean": -16, "curl": -12, "twist": -1, "neck": 14, "hand_n": [-0.52, -0.40], "blade": -164, "hand_f": [0.78, 0.0], "bend_f": 1, "foot_n": [-0.42, 0, 10], "foot_f": [0.46, -0.08, -14]},')
pose('"r4_wind": {"from": "r3_end", "hip": [0.20, -0.80], "lean": -8, "curl": -4, "twist": -0.4, "neck": 8, "hand_n": [-0.20, 0.36], "bend_n": 1, "blade": -192, "hand_f": [0.94, -0.12], "bend_f": 1, "foot_n": [-0.16, -0.14, 60], "foot_f": [0.44, 0, 0]},')
pose('"weak": {"from": "stance", "hip": [-0.10, -0.76], "lean": 26, "curl": 24, "twist": -0.3, "neck": 24, "look": 34, "hand_n": [0.16, 0.985], "hand_f": [0.10, 0.44], "bend_f": -1, "blade": 74, "foot_n": [-0.42, 0, 8], "foot_f": [0.34, 0, 0], "wind": [0, 0]},')
a='"hand_f": [[0.1, [0.20, 0.96]], [0.6, [0.0, 0.98]]], '; assert t.count(a)==1; t=t.replace(a,'')      # the hand stays at the ribs
open('game/steps.gd','w').write(t)
ed('game/figure.gd',[
('''## Whoever goes through a blow glows in gold, so that nobody wonders why it does not stop him.
func glows() -> bool:
	return sim != null and body.state == S.ATTACK and body.armor_left > 0 and body.t <= body.move().startup
''','''## The line of light round him: gold for whoever goes through a blow, so that nobody wonders why it does not stop him; and a thin one in the moment in which
## a blow with the body lands, so that one sees whose limb it is. "": none.
func glows() -> String:
	if sim == null or body.state != S.ATTACK:
		return ""
	if body.armor_left > 0 and body.t <= body.move().startup:
		return "gold"
	return "light" if body.move().id in ["hilt", "knee", "kick"] and body.t >= body.move().startup - 1 and body.t < body.move().startup + body.move().active else ""
''')])
ed('game/ring.gd',[
('''	if not f.glows():
		return
''','''	var tone := f.glows()
	if tone == "":
		return
'''),
('s.facing < 0, GameData.COLOURS.goal)','s.facing < 0, GameData.COLOURS.goal if tone == "gold" else Color(GameData.FEEL.blade[3] as String))'),
('''		for i in sim.rules.rounds_to_win:
			var at := Vector2(from + way * (6.0 + i * 12.0), 24.0)
''','''		for i in sim.rules.rounds_to_win:                          # the rounds he has won, under the far end of his bar
			var at := Vector2(from + way * (long - 6.0 - i * 12.0), 24.0)
'''),
('- (40.0 if near else 58.0)' if False else 'lerpf(58.0, 47.0, _zoom)','lerpf(54.0, 47.0, _zoom)'),
('			ActStep.freeze(e.stop)\n','			ActStep.freeze(e.stop)\n			SndLayers.play("ring", {}, where, {"ring": RINGS[other.repels % RINGS.size()]})      # each repel rings a little higher or lower than the last one\n'),
])
t=open('game/ring.gd').read()
i=t.index('		# posture grows from the middle'); j=t.index("	hud._big(Vector2(picture.x * 0.5, 8)",i)
t=t[:i]+'''		# posture, the bar that decides: under the clock, from the middle outward. Light, then gold; nearly full it blinks and shakes
		var hurt := float(sim.posture[who]) / int(GameBout.POSTURE.most)
		var full := roundf(picture.x * 0.30)
		var start := Vector2(picture.x * 0.5 + way * 2.0, 28.0) + (Vector2(sin(clock * 2.1), cos(clock * 1.7)).round() if hurt > 0.85 else Vector2.ZERO)
		_bar(hud, start.x - way, start.y - 1.0, way, full + 2.0, 8.0, 1.0, col.line)
		_bar(hud, start.x, start.y, way, full, 6.0, hurt, (col.ink if clock / 4 % 2 == 0 else col.health) if hurt > 0.85 else col.goal if hurt > 0.55 else col.light)
'''+t[j:]
a='const FAR: float'; assert t.count(a)==1
t=t.replace(a,'## The ring of metal after a repel: layers of sound (kit/sound/snd_layers.gd), x is how high. In turns, so that a long exchange is a small tune.\nconst RINGS: Array[String] = ["on_metal_2 +1 x1.5 | on_metal_1 -4 x2.2 @3", "on_metal_2 +1 x1.68 | on_metal_1 -4 x2.0 @3", "on_metal_2 +1 x1.33 | on_metal_1 -4 x2.4 @3", "on_metal_2 +1 x2.0 | on_metal_1 -4 x1.8 @3"]\n'+a)
open('game/ring.gd','w').write(t)
b=open('game/bout.gd').read()
b=b.replace('near: how much closer the picture comes, 2 if nothing is said.','near: how much closer the picture comes, 1.5 if nothing is said.').replace('"near": 1.5, ','"near": 1.25, ')
open('game/bout.gd','w').write(b)
for p in ['game/ring.gd','tests/test_rules.gd']:
    t=open(p).read(); assert 'get("near", 2.0)' in t; t=t.replace('get("near", 2.0)','get("near", 1.5)'); open(p,'w').write(t)
