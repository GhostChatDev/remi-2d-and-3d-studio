class_name GameData
extends RefCounted
## Every number, word and place of this game. Change, save, press play. What each does to the feel: GUIDE.md.

## Metres, seconds, health points. eye: of the ground; walk, crouch: parts of the speed of the weapon in hand; quick, stop: how soon he is fast and stands again: a
## shot is only exact from somebody who stands. high: jump. armour takes `armour_part` of a hit until it is used up.
const BODY: Dictionary = {"health": 100, "eye": 1.58, "eye_low": 1.10, "tall": 1.74, "tall_low": 1.28, "walk": 0.52, "crouch": 0.38, "quick": 38.0, "stop": 46.0, "high": 1.28, "pull": 17.0, "armour_part": 0.5,
	"head": 1.50, "legs": 0.80, "head_times": 4.0, "legs_times": 0.75}
## The weapons, by name. price; slot 0 the long one, 1 the short one, 2 the knife. mag, bag: shots in it, and more in the bag. auto. gap: seconds between two shots.
## harm: of one hit; far: what is left of it for each 10 m; through: what armour lets by. pellets. spread: degrees off when he stands; run, air: what moving and
## jumping add; each: what every shot adds, calm: how fast that goes. kick: degrees up for a shot, side: and to the sides after the sixth: a pattern one can learn.
## load: seconds; one: each shot is loaded alone. zoom: with the aim button. speed: metres a second with it in hand. weight 1..3: sound and shake.
## at: where it is held (right, up, before the eye); nose: how long it is; sight: how high one
## looks through it.
const GUNS: Dictionary = {
	"wren": {"price": 0, "slot": 1, "mag": 15, "bag": 60, "auto": false, "gap": 0.13, "harm": 27.0, "far": 0.88, "through": 0.52, "pellets": 1, "spread": 0.35, "run": 1.6, "air": 7.0, "each": 0.45, "calm": 3.2, "kick": 1.0, "side": 0.25, "load": 1.7, "one": false, "zoom": 1.15, "speed": 5.6, "weight": 1, "at": Vector3(0.12, -0.155, 0.27), "sight": 0.083, "nose": 0.20},
	"hornet": {"price": 1250, "slot": 0, "mag": 30, "bag": 120, "auto": true, "gap": 0.070, "harm": 24.0, "far": 0.82, "through": 0.58, "pellets": 1, "spread": 0.55, "run": 0.9, "air": 6.0, "each": 0.16, "calm": 3.0, "kick": 0.44, "side": 0.42, "load": 2.0, "one": false, "zoom": 1.25, "speed": 5.4, "weight": 1, "at": Vector3(0.13, -0.165, 0.24), "sight": 0.0965, "nose": 0.29},
	"bramble": {"price": 1100, "slot": 0, "mag": 7, "bag": 28, "auto": false, "gap": 0.82, "harm": 19.0, "far": 0.55, "through": 0.50, "pellets": 9, "spread": 2.7, "run": 0.6, "air": 3.0, "each": 0.0, "calm": 3.0, "kick": 4.2, "side": 0.5, "load": 0.52, "one": true, "zoom": 1.10, "speed": 5.0, "weight": 3, "at": Vector3(0.13, -0.160, 0.22), "sight": 0.085, "nose": 0.53},
	"kestrel": {"price": 2900, "slot": 0, "mag": 30, "bag": 90, "auto": true, "gap": 0.098, "harm": 35.0, "far": 0.95, "through": 0.76, "pellets": 1, "spread": 0.22, "run": 3.2, "air": 9.0, "each": 0.12, "calm": 2.6, "kick": 0.62, "side": 0.62, "load": 2.3, "one": false, "zoom": 1.35, "speed": 4.9, "weight": 2, "at": Vector3(0.13, -0.170, 0.22), "sight": 0.1045, "nose": 0.55},
	"heron": {"price": 4750, "slot": 0, "mag": 5, "bag": 20, "auto": false, "gap": 1.35, "harm": 112.0, "far": 0.99, "through": 0.95, "pellets": 1, "spread": 4.2, "run": 4.0, "air": 10.0, "each": 0.0, "calm": 3.0, "kick": 3.4, "side": 0.4, "load": 2.9, "one": false, "zoom": 4.2, "speed": 4.4, "weight": 3, "at": Vector3(0.13, -0.175, 0.20), "sight": 0.104, "nose": 0.69},
	"knife": {"price": 0, "slot": 2, "mag": 1, "bag": 0, "auto": true, "gap": 0.48, "harm": 42.0, "far": 1.0, "through": 0.85, "pellets": 1, "spread": 0.0, "run": 0.0, "air": 0.0, "each": 0.0, "calm": 3.0, "kick": 0.0, "side": 0.0, "load": 0.1, "one": false, "zoom": 1.0, "speed": 6.0, "weight": 1, "at": Vector3(0.17, -0.190, 0.24), "sight": 0.1, "nose": 0.2},
}
const REACH: float = 1.7                   # metres of the knife
## The list in the shop, in the order of the keys 1 to 6. "armour" is no weapon.
const SHOP: Array[String] = ["hornet", "bramble", "kestrel", "heron", "armour"]
const ARMOUR_PRICE: int = 650
const MONEY: Dictionary = {"start": 800, "most": 16000, "win": 3000, "loss": 1500, "loss_more": 500, "loss_most": 3000, "kill": 300, "knife_kill": 1500, "plant": 300}

## A match: rounds to win, and after how many the sides change. Seconds: buy: nobody can go yet; round; plant and defuse: the button held; fuse: until it goes off; over: the pause.
const MATCH: Dictionary = {"win": 5, "half": 4, "side": 4, "buy": 7.0, "round": 95.0, "plant": 2.6, "fuse": 32.0, "defuse": 5.0, "over": 4.5, "blast": 14.0}
## Those who are no people. sees: half the angle; reach: metres; wait: seconds until he shoots at somebody he has just seen; off: degrees he is wrong at first, and
## settle: seconds until that is gone; burst: shots, then he waits. easy: mates and foes in the easy mode of the title (times on wait and off of the foes).
const MIND: Dictionary = {"sees": 62.0, "reach": 60.0, "wait": [0.28, 0.55], "off": 4.4, "settle": 0.55, "least": 0.9, "turn": 460.0, "burst": [3, 6], "easy": 1.8, "hears": 24.0}
const SIDES: Dictionary = {
	"raider": {"name": "RAIDERS", "says": "Bring the charge to A or B", "colour": Color("#f0913c"), "model": "res://art/raider.glb"},
	"warden": {"name": "WARDENS", "says": "Keep A and B safe", "colour": Color("#5fb0ff"), "model": "res://art/warden.glb"}}
const NAMES: Array[String] = ["Moss", "Tarn", "Ilka", "Brandt", "Sorrel", "Wick", "Juno", "Pike"]

## The town, from above. # house, . ground, c low boxes (one shoots over them and climbs on), C high ones, a and b the two places, R and W where the sides begin.
const TILE: float = 2.4
const TOWN: Array[String] = [
	"##############################",
	"#bbbbbb#####WWWWWW####aaaaaaa#",
	"#bbbbbb.....WWWWWW....aaaaaaa#",
	"#bbCbbb..##........##.aaaCaaa#",
	"#bbbbcb.###......CC###aacaaaa#",
	"#cbbbbb.###..CC....###aaaaaac#",
	"####..#####........####.######",
	"####..####....##....###..#####",
	"###...####C...##....##...#####",
	"###..c####......C...##..c#####",
	"###........C..........C......#",
	"###...####....cc.C..####.....#",
	"####..#####.CC.....######....#",
	"####..#####..##..########....#",
	"###...#####..##..########.cc.#",
	"###.c......................C.#",
	"###........................c.#",
	"######..####.......####......#",
	"######..####.c.....####..#####",
	"######.....RRRRRRR.......#####",
	"######.....RRRRRRR.......#####",
	"##############################",
]
const HOUSE: Array[float] = [4.2, 5.4, 6.6]      # how high houses are
const LOW: float = 1.2
const HIGH: float = 2.4

const COLOURS: Dictionary = {"ink": Color("#15171c"), "paper": Color("#f4f1e8"), "hurt": Color("#e8524a"), "light": Color("#ffd27a"), "good": Color("#8fe388"), "low": Color("#d8c7a0")}
const SKIES: Dictionary = {
	"noon": {"down": -46.0, "round": -38.0, "sun": Color("#fff0d6"), "top": Color("#5fa8e0"), "low": Color("#f0e6d0"), "water": Color("#c9ae7c")},
	"evening": {"down": -20.0, "round": -58.0, "sun": Color("#ffb27a"), "top": Color("#5a6cb0"), "low": Color("#ffc890"), "water": Color("#a8845c")}}
static var SKY: String = "noon"
static var LOOK: String = "finished"
## wide: degrees from top to bottom; turn: degrees a second with the right stick; mouse, thumb: degrees for a px of mouse or finger; help: a stick or thumb turns so much slower on somebody.
static var CAMERA: Dictionary = {"wide": 62.0, "turn": 200.0, "mouse": 0.075, "thumb": 0.19, "help": 0.45}

const WORDS: Dictionary = {
	"begin": "Press jump", "begin_touch": "Tap to play", "again": "Jump: a new match", "again_touch": "Tap: a new match",
	"keys": "Move  WASD     Look  mouse     Shoot  left     Aim  right     Load  R     Weapons  1 2 3     Plant, defuse, take  E     Walk  Shift     Crouch  Ctrl     Shop  B",
	"won": "ROUND WON", "lost": "ROUND LOST", "match_won": "YOU WON THE MATCH", "match_lost": "THEY WON THE MATCH", "swap": "The sides change", "down": "You are down. You see with the eyes of %s",
	"plant": "Hold E to set the charge", "defuse": "Hold E to stop the charge", "you_have": "You carry the charge", "planted": "THE CHARGE IS SET", "shop": "Buy: press the number     Go: jump", "shop_touch": "Tap what you want"}
## The buttons for thumbs. FIRE and AIM are the big ones: player.gd reads them so while fingers play; a controller in the hands has them on its triggers.
const THUMBS: Array[Array] = [["A", "JUMP"], ["X", "FIRE"], ["B", "AIM"], ["Y", "USE"], ["RT", "LOAD"], ["LT", "GUN"]]
const MUSIC: String = ""
