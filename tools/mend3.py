import re
def ed(p,ch):
    t=open(p).read()
    for a,b in ch:
        assert t.count(a)==1,(p,t.count(a),a[:110]); t=t.replace(a,b)
    open(p,'w').write(t)
t=open('game/steps.gd').read()
def pose(line):
    global t
    k=re.match(r'"(\w+)"',line).group(1); n=re.compile(r'^\t"%s": .*$'%k,re.M); assert len(n.findall(t))==1,k
    t=n.sub(lambda m:'\t'+line,t)
def after(k,line):
    global t
    n=re.compile(r'^\t"%s": .*$'%k,re.M); assert len(n.findall(t))==1,k
    t=n.sub(lambda m:m.group(0)+'\n\t'+line,t)
pose('"t_hit": {"from": "t_mid", "hip": [0.32, -0.80], "lean": 14, "curl": 0, "twist": 1, "stretch": 1.06, "neck": -8, "look": -2, "hand_n": [0.92, -0.42], "hand_f": [-0.84, -0.06], "blade": -4, "foot_n": [-0.76, 0, 50], "foot_f": [0.80, 0, 0], "wind": [-18, -4]},')
pose('"s_aside": {"from": "ready", "hip": [-0.06, -0.54], "lean": -72, "curl": -14, "twist": -0.4, "neck": 48, "look": 6, "hand_n": [0.30, 0.86], "hand_f": [-0.10, 0.80], "blade": 24, "foot_n": [-0.44, 0, 0], "foot_f": [0.48, 0, -10], "wind": [-4, -8]},')
pose('"h_chin": {"from": "ready", "hip": [0.02, -0.98], "lean": -30, "curl": -26, "twist": 0.6, "neck": -44, "look": -60, "hand_n": [-0.70, 0.30], "hand_f": [-0.60, 0.10], "blade": 150, "foot_n": [-0.36, 0, 24], "foot_f": [0.30, -0.10, 40], "wind": [10, 12]},')
pose('"on_face": {"from": "on_knees", "hip": [-0.02, -0.17], "lean": 88, "curl": 2, "neck": -4, "look": 0, "hand_n": [-0.50, -0.66], "hand_f": [-0.66, -0.50], "blade": 176, "foot_n": [-0.98, -0.06, 86], "foot_f": [-0.90, -0.02, 86], "wind": [0, 0], "air": 1},')
after('r3_wind','"r3_mid": {"from": "r3_wind", "hip": [0.30, -0.77], "lean": 12, "curl": 0, "twist": 0.1, "neck": -4, "hand_n": [0.36, -0.40], "blade": -152, "hand_f": [0.20, 0.20], "foot_n": [-0.38, 0, 34], "foot_f": [0.62, 0, 0], "wind": [-8, 0]},')
after('r4_wind','"r4_mid": {"from": "r4_wind", "hip": [0.42, -0.90], "lean": 2, "curl": 10, "hand_n": [-0.28, 0.44], "blade": -196, "hand_f": [0.86, 0.04], "foot_n": [0.44, -0.40, 46], "foot_f": [0.42, 0, 14], "wind": [-6, 4]},')
def mv(k,line):
    global t
    n=re.compile(r'^\t"%s": \{"phases".*$'%k,re.M); assert len(n.findall(t))==1,k
    t=n.sub(lambda m:'\t'+line,t)
mv('row_3','"row_3": {"phases": {"startup": 5, "active": 3, "recovery": 15}, "blown": [3, 8], "keys": [[-1, "r2_end"], [1.8, "r3_wind", {"ease": "out", "hold": 0.6}], [4, "r3_mid", "in"], [5, "r3_hit", {"ease": "linear", "hold": 2.6}], [9, "r3_end", {"ease": "out", "hold": 4}], [22, "ready", "both"]]},')
mv('row_4','"row_4": {"phases": {"startup": 6, "active": 3, "recovery": 15}, "blown": [4, -4], "keys": [[-1, "r3_end"], [2.4, "r4_wind", {"ease": "out", "hold": 0.6}], [5, "r4_mid", "in"], [6, "r4_hit", {"ease": "linear", "hold": 2.6}], [10, "r4_end", {"ease": "out", "hold": 3}], [23, "ready", "both"]]},')
mv('sway_over','"sway_over": {"phases": {"active": 24}, "whole": true, "pictures": {"active": [0, 1, 2, 3, 4, 5, 6, 8, 10, 11, 12, 13, 14, 15, 17, 20, 23]}, "keys": [[-1, "ready"], [1.4, "crouched", "out"], [4, {"from": "s_over", "hip": [0.02, -1.14], "foot_n": [-0.30, -0.30, 60], "foot_f": [0.20, -0.44, 20]}, "in"], [8, "s_over", "out"], [12, {"from": "s_over", "hip": [0.04, -1.24], "foot_n": [-0.24, -0.56, 30], "foot_f": [0.32, -0.50, -4]}, "in"], [14.5, {"from": "crouched", "hand_n": [0.40, 0.60], "blade": 0}, "in"], [23, "ready", "both"]]},')
mv('sway_aside','"sway_aside": {"phases": {"active": 24}, "whole": true, "pictures": {"active": [0, 1, 2, 3, 4, 6, 9, 13, 16, 18, 19, 20, 21, 23]}, "keys": [[-1, "ready"], [1.6, {"from": "s_aside", "hip": [-0.10, -0.72], "lean": -30, "neck": 24, "hand_n": [0.42, 0.66]}, "linear"], [4, "s_aside", {"ease": "out", "hold": 12, "drift": 0.06}], [23, "ready", "both"]]},')
i=t.index('\t"win": {"phases"')
t=t[:i]+'''	"raise": {"phases": {"active": 26}, "whole": true, "pictures": 12, "keys": [[-1, "x_stand"], [6, {"from": "x_stand", "hand_n": [0.30, 0.92], "blade": 66}, "both"], [25, "up_high", "both"]]},
'''+t[i:]
open('game/steps.gd','w').write(t)
b=open('game/bout.gd').read()
i=b.index('	"finish_turn": {\n');j=b.index('\n}\n',i)
b=b[:i]+'''	"finish_turn": {
		"me": [[0, "low_cut", "startup", 0.0, 1.0], [8, "low_cut", "active", 0.0, 1.0], [14, "low_cut", "recovery", 0.0, 0.8], [30, "pin", "startup", 0.0, 1.0], [46, "pin", "active", 0.0, 1.0], [66, "pin", "recovery", 0.0, 1.0]],
		"they": [[0, "stagger", "loop", 0.0, 0.1], [8, "hurt_low", "stun", 0.0, 0.3], [14, "sink", "stun", 0.62, 1.0]],
		"way": [[8, -1100], [30, -1250], [46, -1250], [92, -1250]], "strikes": [[8, 3, 300], [46, 4, 250]]},'''+b[j:]
b=b.replace('"way": [[6, -1000], [18, -960], [33, -1000], [80, -1000]], ','"near": 1.5, "way": [[6, -1000], [18, -960], [33, -1000], [80, -1000]], ')
assert '"near": 1.5' in b
b=b.replace('"ko_steps": 110','"ko_steps": 96')
b=b.replace('## strikes: [step, weight, height in mm]. The world stands still at each.','## strikes: [step, weight, height in mm]. The world stands still at each. near: how much closer the picture comes, 2 if nothing is said.')
open('game/bout.gd','w').write(b)
ed('game/fight.gd',[('''				edge[d.who] = GameBout.POSTURE.edge_steps
''','''				edge[d.who] = GameBout.POSTURE.edge_steps
				d.push_left = maxi(int(GameBout.POSTURE.cross) - gap, 0)      # and room for the answer
				d.dir_x = -d.face_x
''')])
ed('game/ring.gd',[
('''		"armor":                               # here `who` is the one who goes on
			ActStep.freeze(5)
			ActJuice.hit(where, 1, -way)
''','''		"armor":                               # here `who` is the one who goes on: it springs off him, in gold
			ActStep.freeze(5)
			ActJuice.burst(where, 10, GameData.COLOURS.goal)
			_flares.append({"at": by.who.position + Vector2(0, -42), "t": 0, "big": 1, "way": way.x, "shell": true})
'''),
('''		if f.get("line", false):
			_line(c, f)
''','''		if f.get("line", false):
			_line(c, f)
		elif f.get("shell", false):
			var r: float = 26.0 + f.t * 1.5
			for i in range(-6, 7):                       # half a ring before him
				var at: Vector2 = f.at + Vector2.from_angle(i * 0.2 + (0.0 if f.way > 0.0 else PI)) * r
				c.draw_rect(Rect2((at - Vector2(2, 2)).round(), Vector2(4, 4) if f.t < 5 else Vector2(2, 2)), GameData.COLOURS.goal if absi(i) % 2 == 0 else GameData.COLOURS.light)
'''),
('	var part := lerpf(1.0, 2.0, smoothstep(0.0, 1.0, _zoom))\n','''	if near:
		_close = GameBout.SCENES[sim.fighters[sim.finish_by].move().id].get("near", 2.0)
	var part := lerpf(1.0, _close, smoothstep(0.0, 1.0, _zoom))
'''),
('var _zoom: float = 0.0                 # 1: twice as near\n','var _zoom: float = 0.0                 # 1: as near as _close\nvar _close: float = 2.0\n'),
('''	_say_left = maxi(_say_left - 1, 0)
''','''	if _zoom == 0.0 or _say != "K.O.":         # it waits until the picture is wide again
		_say_left = maxi(_say_left - 1, 0)
'''),
('	if _say_left > 0 and teaches:\n','	if _say_left > 0 and teaches and (_zoom == 0.0 or _say != "K.O."):\n'),
])
ed('game/figure.gd',[
('''## For the picture: a clip of the sheet''','''## Whoever goes through a blow glows in gold, so that nobody wonders why it does not stop him.
func glows() -> bool:
	return sim != null and body.state == S.ATTACK and body.armor_left > 0 and body.t <= body.move().startup


## For the picture: a clip of the sheet'''),
('''	var v := body.view()
	v.t = v.t / 1000.0
''','''	var v := body.view()
	v.t = v.t / 1000.0
	_cheer = _cheer + 1 if v.clip == "win" else 0
	if _cheer > 0 and _cheer < 78:             # he looks down first, then the blade goes up (asked three times in a step)
		return {"clip": "raise", "phase": "active", "t": _cheer / 78.0}
'''),
('var _face_down: bool = false\n','var _face_down: bool = false\nvar _cheer: int = 0\n'),
])
for p in ['game/duelist.gd','game/rival.gd']:
    ed(p,[('	show_picture()\n','	show_picture()\n	modulate = Color(1.0, 0.86, 0.45) if figure != null and figure.glows() and clock / 2 % 2 == 0 else Color.WHITE\n')])
ed('game/mind.gd',[('''	return back if _wait > 14 and sim.gap < ROOM_ else 0                   # between two rows he makes room, and comes again
''','''	if _wait > 14 and sim.gap < ROOM_:     # between two rows he makes room, and comes again
		return back
	return 0
'''),
('		return on if sim.gap > ROOM_ + 300 or _wait < 12 else 0\n','''		if sim.gap > ROOM_ + 300 or _wait < 12:
			return on
		return [on, 0, back, 0][_wait / 13 % 4]      # half a step in, half a step out: he looks for his moment
''')])
ed('tests/bot.gd',[('_dice.randf() < 0.6: ','_dice.randf() < 0.8: '),('for i in 20:\n','for i in 30:\n')])
