class_name GameHalls
extends RefCounted
## What makes this game a castle: the skills that lie in it, the seat where he rests, the one that flies. The rooms themselves, the hero and the walker
## stand in data.gd. Lengths in px of the picture, times in steps (60 a second), speeds in px a step.

## Everything at once, as many times as below and in data.gd: wings: how high the second jump goes, foes: their health, harm: what their blows cost,
## flyers: how fast they dive.
const TIMES: Dictionary = {"wings": 1.0, "foes": 1.0, "harm": 1.0, "flyers": 1.0}

## Letter in ROOM -> what he can do once he has touched it. skill: a word of ActFeel.off ("air_jump", "wall", "dash", "air_dash", or a blow). Until then
## he can not do it, so a way that needs it is a gate. says: the words when he finds it, press: the buttons shown, until: what he then does, after which they
## are gone: "air_jump", "wall_jump", a state ("dash", "wall") or a blow. sign: its picture, one sign is two px.
const SKILLS: Dictionary = {
	"j": {"skill": "air_jump", "name": "WINGS", "says": "JUMP ONCE MORE IN THE AIR", "press": ["act_jump", "act_jump"], "until": "air_jump", "colour": Color("#8fe4ff"),
		"sign": ["#.......#", "##.....##", "###...###", ".###.###.", ".#######.", "...###...", "....#...."]},
	"k": {"skill": "wall", "name": "CLAWS", "says": "HOLD A WALL AND JUMP OFF IT", "press": ["act_jump"], "until": "wall_jump", "colour": Color("#ffb86a"),
		"sign": ["#..#..#..", "##.##.##.", ".#..#..#.", ".##.##.##", "..#..#..#", "..#..#..#", "...#..#.."]},
}
const SAYS: int = 200                  # steps the words of a find stay

## One room is a multiple of this many signs of ROOM. They must fill PICTURE of data.gd: 20 x 24 px wide, 12 x 24 px high. Another PICTURE or TILE wants another CELL,
## and a ROOM drawn for it. Where the wall between two of them is more open than closed, they are one room.
const CELL: Vector2i = Vector2i(20, 12)

## Steps in which nobody attacks when a game begins.
const CALM: int = 60

## The one that flies: what is different from the walker (FOE in data.gd). look: its sheet in art/. hp and damage: times that of the walker.
const FOES: Dictionary = {
	"y": {"look": "flyer", "kind": "flyer", "brain": "hover", "flies": true, "size": Vector2i(34, 30), "hp": 0.4, "damage": 0.5, "speed": 1.4, "sight": 230, "sight_y": 210, "rest": 70, "weight": 1.0, "touch": false, "material": "cloth",
		"pattern": {"type": "swoop", "warn": 32, "speed": 5.4, "steps": 44, "recover": 44}},
}


static func times(what: String, n: float) -> int:
	return maxi(roundi(n * float(TIMES[what])), 1)
