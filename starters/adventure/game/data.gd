class_name GameData
extends RefCounted
## Every number, word and place of this game. Change, save, press play. What each does to the feel: GUIDE.md.

## Metres, seconds. jump: how high; rise: seconds to the top; fall: so much faster down; coyote, buffer: how late and how early a jump still counts.
const HERO: Dictionary = {
	"hp": 6, "speed": 5.4, "quick": 42.0, "stop": 55.0, "turn": 14.0,
	"jump": 1.75, "rise": 0.36, "fall": 1.55, "cut": 0.45, "coyote": 0.10, "buffer": 0.13,
	"dash": 11.0, "dash_time": 0.26, "dash_rest": 0.35, "safe": 0.8,        # safe: seconds after a blow in which nothing hurts
}
## X, X, X. clip: his move; hit: from .. to of it (0..1) the blade cuts; far, wide: metres and degrees before him; push: how far they fly; next: from here on the next blow may begin.
const BLOWS: Array[Dictionary] = [
	{"clip": "sword_1", "hit": [0.25, 0.6], "far": 2.3, "wide": 130.0, "damage": 1, "push": 3.0, "step": 3.0, "next": 0.62, "stop": 0.05},
	{"clip": "sword_2", "hit": [0.25, 0.6], "far": 2.3, "wide": 150.0, "damage": 1, "push": 3.0, "step": 3.0, "next": 0.62, "stop": 0.05},
	{"clip": "sword_3", "hit": [0.35, 0.7], "far": 2.6, "wide": 170.0, "damage": 2, "push": 8.0, "step": 5.0, "next": 0.95, "stop": 0.10},
]
const FOE: Dictionary = {"hp": 4, "speed": 2.6, "sees": 9.0, "near": 2.0, "warn": 0.62, "far": 2.5, "wide": 90.0, "damage": 1, "rest": 1.1, "push": 6.0, "stun": 0.35}

## The land, seen from above: one sign is a square of TILE metres. 0..9: ground so many steps of STEP high. ~ water. One row lies one square nearer to us than the row before.
const TILE: float = 2.0
const STEP: float = 1.0
const LAND: Array[String] = [
	"~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
	"~~~3333322~~~~~~~~~44444~~~~~~",
	"~~33333222111~~~~~~44444~~~~~~",
	"~33333222111111~~~~34444~~~~~~",
	"~11111111111111~~~~33333~~~~~~",
	"~11111111111111~~1~22333~~~~~~",
	"~11111111111111111~2222222~~~~",
	"~11111111111111111~11112222~~~",
	"~11111111111111~~1~11111222~~~",
	"~~111111111111~~~~~11111111~~~",
	"~~~1111111111~~~~~~~111111~~~~",
	"~~~~~1111~~~~~~~~~~~~~~~~~~~~~",
	"~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
]
## What stands on it, the same squares. P hero, f foe, G the light he wants, o coin, T tree, H house, B barrel (breaks), C chest (opens), L lantern, . nothing. 1 2 3 ...: the way the test player walks.
const THINGS: Array[String] = [
	"..............................",
	"...o.C.T............T..T......",
	"...o...T..............G.......",
	"..T..........T.......7........",
	".......B......................",
	"..H.......f........6..o.......",
	".......P.L..1...2.....L.......",
	"................o..3.....o....",
	".......o..B........o...f.5....",
	"...T.....o..T......T.4........",
	"....T....o............T.......",
	"..............................",
	"..............................",
]
const THING: Dictionary = {        # sign -> [model, width of what one bumps into (0: walks through), height, turned by]
	"T": ["tree", 0.5, 3.0, 0.0], "H": ["old_house", 3.0, 4.0, 0.0], "B": ["barrel", 0.8, 0.9, 0.0], "C": ["chest", 0.9, 0.8, 0.0], "L": ["lantern", 0.3, 1.8, 0.0]}

const COLOURS: Dictionary = {
	"grass": Color("#86c765"), "earth": Color("#b58a5e"), "stone": Color("#8f98a8"), "water": Color("#3f9fd0"), "foam": Color("#d8f4ff"), "sky": Color("#8fd0ee"), "low": Color("#e8f4e4"),
	"coin": Color("#ffc83c"), "light": Color("#ffe27a"), "ink": Color("#26162c"), "paper": Color("#fff8ea"), "hurt": Color("#e8524a")}
const SUN: Dictionary = {"down": -50.0, "round": -40.0, "colour": Color("#fff4e0")}
## far: metres behind him; high: degrees from above; wide: how much one sees; turn: degrees a second with the right stick or Q and E; behind: how fast it comes behind him by itself (0: never)
const CAMERA: Dictionary = {"far": 8.2, "high": 27.0, "wide": 48.0, "turn": 130.0, "behind": 0.55, "soft": 7.0, "mouse": 0.18}

const WORDS: Dictionary = {
	"begin": "Press jump", "keys": "Move  WASD or arrows     Jump  Space     Cut  X     Dash  C     Look  Q  E", "begin_touch": "Tap to play",
	"won": "The light is yours", "lost": "Down", "again": "Jump: once more", "again_touch": "Tap: once more"}
const THUMBS: Array[Array] = [["A", "JUMP"], ["X", "CUT"], ["B", "DASH"]]
const MUSIC: String = "town"              # a song of kit/sound/songs; "" for none
