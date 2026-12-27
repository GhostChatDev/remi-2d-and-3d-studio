import re
def ed(p,ch):
    t=open(p).read()
    for a,b in ch:
        assert t.count(a)==1,(p,t.count(a),a[:110]); t=t.replace(a,b)
    open(p,'w').write(t)
ed('game/fight.gd',[
('''	var row := m.next.filter(func(way: PackedInt32Array) -> bool: return way[0] == FightInput.LP)
	if a.y == 0:
		goes_on[a.who] = -1 if row.is_empty() else row[0][2]
		still[a.who] = 60
		bounced[a.who] = 1
		a.state = S.HIT
		a.t = 0
		a.dur = GameBout.POSTURE.back_light if not row.is_empty() else GameBout.POSTURE.back_heavy
		a.move_id = -1
		a.queued = -1
		a.buf_btn = 0
		a.push_left = 90
		a.dir_x = -a.face_x
''','''	_spring(a, 90)
'''),
('''func _lose(b: FightBody, much: int) -> void:
''','''## His blow springs back, and him with it. Was it one of a row, the next one may follow soon.
func _spring(a: FightBody, back: int) -> void:
	if a.y > 0 or a.state != S.ATTACK:
		return
	var row := a.move().next.filter(func(way: PackedInt32Array) -> bool: return way[0] == FightInput.LP)
	goes_on[a.who] = -1 if row.is_empty() else row[0][2]
	still[a.who] = 60
	bounced[a.who] = 1
	a.state = S.HIT                              # the kit's word for: can not act now
	a.t = 0
	a.dur = GameBout.POSTURE.back_light if not row.is_empty() else GameBout.POSTURE.back_heavy
	a.move_id = -1
	a.queued = -1
	a.buf_btn = 0
	a.push_left = back
	a.dir_x = -a.face_x


func _lose(b: FightBody, much: int) -> void:
'''),
('''			e.damage -= int(e.damage) * int(GameBout.POSTURE.shrug) / 100
''','''			e.damage -= int(e.damage) * int(GameBout.POSTURE.shrug) / 100
			_spring(d, maxi(int(GameBout.POSTURE.cross) + 150 - gap, 90))       # and whoever struck is thrown back a step: he sees what comes, and can still guard
'''),
])
ed('game/figure.gd',[
('''	if now == _was:
''','''	elif now == S.HIT and body.t == 0 and _was == S.ATTACK and not _swung and sim != null and sim.bounced[body.who] == 1:      # repelled in the very step of the contact: it was a swing all the same
		_swung = true
		who.tell("swing", {"move": "cut", "weight": 1})
	if now == _was:
'''),
])
t=open('game/figure.gd').read()
print(t[t.index('func _tell'):t.index('func _tell')+900])
for p in ['game/duelist.gd','game/rival.gd']:
    t=open(p).read(); i=t.index('	modulate = '); j=t.index('\n',i)+1; t=t[:i]+t[j:]; open(p,'w').write(t)
ed('game/ring.gd',[
('var _ends := Node2D.new()  ','var _gold: Array[Node2D] = []          # behind whoever goes through: his shape, one px larger all round\nvar _ends := Node2D.new()  '),
('''	_over_all.z_index = 30
''','''	for one: GameFigure in figures:
		var g := Node2D.new()
		g.material = ShaderMaterial.new()
		(g.material as ShaderMaterial).shader = preload("res://kit/feel/fx_flat.gdshader")
		add_child(g)
		move_child(g, rival.get_index())
		g.draw.connect(_draw_gold.bind(g, one))
		_gold.append(g)
	_over_all.z_index = 30
'''),
('''	_over_all.queue_redraw()
''','''	_over_all.queue_redraw()
	for g in _gold:
		g.queue_redraw()
'''),
('''## A mark of its own shape''','''func _draw_gold(g: Node2D, f: GameFigure) -> void:
	if not f.glows():
		return
	var s: Dictionary = f.who.state()
	var art: SprSheet = f.sheet()
	for off: Vector2 in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		art.draw(g, s.clip, s.phase, s.t, f.who.position + off, s.facing < 0, GameData.COLOURS.goal)


## A mark of its own shape'''),
('''	var col := GameData.COLOURS
	var picture := hud.get_viewport_rect().size
	var long :=''','''	if _zoom > 0.3:                                    # a finish has the picture for itself
		return true
	var col := GameData.COLOURS
	var picture := hud.get_viewport_rect().size
	var long :='''),
('else "K.O.", 90)','else "K.O.", 60)'),
])
b=open('game/bout.gd').read()
a='[14, "sink", "stun", 0.62, 1.0]]'; assert a in b
b=b.replace(a,'[13, "sink", "stun", 0.62, 1.0], [27, "sink", "stun", 1.0, 1.0]]').replace('[30, -1250], [46, -1250], [92, -1250]]','[30, -1200], [46, -1060], [66, -1060], [92, -1200]]')
open('game/bout.gd','w').write(b)
t=open('game/steps.gd').read()
def pose(line):
    global t
    k=re.match(r'"(\w+)"',line).group(1); n=re.compile(r'^\t"%s": .*$'%k,re.M); assert len(n.findall(t))==1,k
    t=n.sub(lambda m:'\t'+line,t)
pose('"r3_mid": {"from": "r3_wind", "hip": [0.34, -0.77], "lean": 18, "curl": 2, "twist": 0.6, "neck": -8, "hand_n": [0.66, -0.36], "blade": -148, "hand_f": [-0.06, 0.32], "foot_n": [-0.39, 0, 40], "foot_f": [0.66, 0, 0], "wind": [-10, 0]},')
pose('"r4_mid": {"from": "r4_wind", "hip": [0.44, -0.95], "lean": -6, "curl": 16, "hand_n": [-0.36, 0.48], "blade": -198, "hand_f": [0.80, 0.14], "foot_n": [0.66, -0.52, 34], "foot_f": [0.38, 0, 24], "wind": [-6, 6]},')
pose('"low_end": {"from": "low_hit", "lean": 34, "twist": 0.6, "hand_n": [0.74, 0.76], "blade": 2, "wind": [2, -6]},')
n=re.compile(r'^\t"sway_over": \{"phases".*$',re.M)
t=n.sub(lambda m:'\t"sway_over": {"phases": {"active": 24}, "whole": true, "pictures": {"active": [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 15, 18, 21, 23]}, "keys": [[-1, "ready"], [1.2, "crouched", "out"], [3, {"from": "s_over", "hip": [0.02, -1.14], "foot_n": [-0.30, -0.30, 60], "foot_f": [0.20, -0.44, 20]}, "in"], [6, "s_over", "out"], [7.5, "s_over"], [10, {"from": "s_over", "hip": [0.04, -1.22], "foot_n": [-0.24, -0.52, 30], "foot_f": [0.32, -0.46, -4]}, "in"], [12, {"from": "crouched", "hand_n": [0.40, 0.60], "blade": 0}, "in"], [23, "ready", "both"]]},',t)
i=t.index('\t"win": {"phases"');j=t.index('\n',i)
t=t[:i]+'''	"win": {"phases": {"loop": 90}, "pictures": 8, "keys": [[0.0, {"from": "up_high", "wind": [-7, -2]}], [0.3, {"from": "up_high", "hip": [0, -0.95], "hand_n": [0.34, -0.90], "blade": -78, "wind": [-3, 3]}], [0.65, {"from": "up_high", "hip": [0, -0.96], "wind": [-9, 1]}], [1.0, {"from": "up_high", "wind": [-7, -2]}]]},'''+t[j:]
open('game/steps.gd','w').write(t)
m=open('game/mind.gd').read(); a='[on, 0, back, 0][_wait / 13 % 4]'; assert a in m
m=m.replace(a,'[on, back, on, 0][_wait / 18 % 4]'); open('game/mind.gd','w').write(m)
