#!/usr/bin/env python3
"""Writes choices.json: every choice of Remi Game Studio, its words, its limits and its colours. The page (choices.js), the game
(godot/choices.gd) and tools/remi.gd of the studio read only that file, so the three can never disagree.
   python3 web/remi/tools/make_choices.py            after a change here; tests/page.test.js says when it was forgotten
The moves come from moves.json, which tools/moves.gd reads out of the kit."""
import json, math, pathlib, re, sys

HERE = pathlib.Path(__file__).resolve().parent.parent


# --- colours: mixed in a space where equal steps look equal (OKLCH) ------------------------------------------------------------------
def hexed(L, C, h):
    for _ in range(40):                                  # less colour until the screen can show it
        a, b = C * math.cos(math.radians(h)), C * math.sin(math.radians(h))
        l, m, s = (L + 0.3963377774 * a + 0.2158037573 * b) ** 3, (L - 0.1055613458 * a - 0.0638541728 * b) ** 3, (L - 0.0894841775 * a - 1.2914855480 * b) ** 3
        rgb = (4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s, -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s, -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s)
        if all(-0.002 <= v <= 1.002 for v in rgb):
            break
        C *= 0.95
    return "#" + "".join("%02x" % round(255 * (12.92 * v if v <= 0.0031308 else 1.055 * v ** (1 / 2.4) - 0.055)) for v in (min(max(x, 0), 1) for x in rgb))


def mix(a, b, t):
    turn = (b[2] - a[2] + 180) % 360 - 180
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + turn * t)


def ramp(points, n):
    """points: [(place 0..1, L, C, h)]"""
    out = []
    for i in range(n):
        t = i / (n - 1)
        k = max(j for j in range(len(points) - 1) if points[j][0] <= t + 1e-9)
        a, b = points[k], points[k + 1]
        out.append(hexed(*mix(a[1:], b[1:], (t - a[0]) / (b[0] - a[0]))))
    return out


# Moods: hue of the shadows, hue of the middle, how strong, and the hue of what hangs.
MOODS = {
    "mist": ("Mist", 265, 205, 1.0, 340), "meadow": ("Meadow", 235, 145, 1.25, 20),
    "ember": ("Ember", 330, 35, 1.45, 285), "lilac": ("Lilac", 280, 312, 1.35, 200)}
# Times: lightness of the darkest, of the middle and of the brightest tone; hue and strength of the sky near the light; the light itself; how high it stands (px in place.gd).
TIMES = {
    "morning": ("Morning", 0.175, 0.60, 0.96, 95, 0.055, 0.0, ["#7a2f3c", "#c4543f", "#f08c48", "#ffc566", "#ffe9a6", "#fffbe6"], 1750),
    "noon": ("Noon", 0.21, 0.69, 0.98, 215, 0.035, 0.0, ["#8a5a2a", "#d08a3a", "#f4bc58", "#ffe08a", "#fff4c8", "#ffffff"], 1815),
    "evening": ("Evening", 0.165, 0.53, 0.90, 52, 0.125, 0.45, ["#5a1838", "#a02c44", "#e4563c", "#ff8a4a", "#ffb868", "#ffe2a4"], 1712),
    "night": ("Night", 0.12, 0.385, 0.76, 235, 0.045, 0.0, ["#26305e", "#4a5c94", "#8094c4", "#b4c8e4", "#dcecf8", "#ffffff"], 1790)}
FIRST = {"air": ["#0b1020", "#141c34", "#1d2f4b", "#294661", "#3a6077", "#558089", "#7ba39a", "#a9c4a6", "#d9dfb6", "#fbf3cf"],      # mist in the morning is the tested place itself
         "cloth": ["#241634", "#45264c", "#6e3c5e", "#9c5c6c", "#c98a80"]}


def world(mood, time):
    if (mood, time) == ("mist", "morning"):
        return FIRST
    _, dark, mid, much, cloth = MOODS[mood]
    _, low, half, top, sky, strong, turns, _, _ = TIMES[time]
    m = mix((half, 0.055 * much, mid), (half, 0.09, 25), turns)
    air = ramp([(0, low, 0.030 * much, dark), (0.22, low + (half - low) * 0.36, 0.045 * much, dark + ((mid - dark + 180) % 360 - 180) * 0.35), (0.6, *m), (1, top, strong, sky)], 10)
    return {"air": air, "cloth": ramp([(0, low + 0.02, 0.05, cloth - 25), (0.5, half * 0.72, 0.085, cloth), (1, half + 0.10, 0.08, cloth + 30)], 5)}


COLOURS = {
    "leaf": ("Leaf green", ["#17463a", "#2f9168", "#4db87a", "#86db93", "#c9f2b4"]), "sea": ("Sea", ["#0f3a48", "#1f7f8a", "#3fb8b4", "#8ae4d0", "#dcfbea"]),
    "sky": ("Sky blue", ["#1a2f66", "#3268b4", "#4f9ee4", "#94cdf8", "#dff4ff"]), "night": ("Night blue", ["#0f1230", "#222a5c", "#3a478c", "#6478bc", "#a8bce4"]),
    "lilac": ("Lilac", ["#26124a", "#54308a", "#8a54c4", "#bd8ae6", "#f0ccff"]), "rose": ("Rose", ["#5a1a44", "#b03c78", "#ec6ea0", "#ffa8c0", "#ffe0e4"]),
    "red": ("Red", ["#4a1030", "#a02440", "#e04848", "#ff8a68", "#ffd0a8"]), "orange": ("Orange", ["#7a2f1c", "#d8652a", "#f5863a", "#ffa659", "#ffd29a"]),
    "gold": ("Gold", ["#6e4418", "#c4841f", "#f2b63c", "#ffdc78", "#fff6cf"]), "sand": ("Sand", ["#5a4038", "#a07a5c", "#d4ae84", "#f0d8b0", "#fff6e0"]),
    "snow": ("Snow", ["#3c4a70", "#8c9cbc", "#ccd8e8", "#f0f6fa", "#ffffff"]), "coal": ("Coal", ["#0a0a14", "#1e2030", "#363a50", "#5c6480", "#98a4bc"])}

# A hero: his sheets in heroes/ (tools/heroes.py; the order is that of links, new ones go to the end), two zones for colours (words, parts in tools/pictures/arcade/cast.py), the light his blade leaves.
HEROES = {
    "remi": {"name": "Remi", "says": "frog with a giant pencil", "zones": [["Skin", ["skin"]], ["Apron and pencil", ["apron", "scarf"]]],
             "blade": ["7a2f1c", "e06a2c", "ffb454", "ffe9a8", "ffffff"], "ghost": ["5cc98a", "3f9a72", "2f6f5c"], "arm": "pencil", "show": ["#4db87a", "#f5863a"]},
    "wanderer": {"name": "Wanderer", "says": "swordsman", "zones": [["Coat", ["coat", "mantle"]], ["Scarf", ["scarf", "lining"]]],
                 "blade": ["1d2a5e", "3f6fb8", "86c4ec", "dcf6ff", "ffffff"], "ghost": ["4f86b8", "3a5f8c", "2f4a72"], "arm": "saber", "show": ["#2a3558", "#bc2430"]},
    "tin": {"name": "Tin", "says": "knight with a cape", "zones": [["Armour", ["steel"]], ["Cape", ["cape", "scarf"]]],
            "blade": ["1d2a5e", "3f6fb8", "86c4ec", "dcf6ff", "ffffff"], "ghost": ["5c8ea4", "3f6a84", "2f4a66"], "arm": "great", "show": ["#7c89a4", "#d44438"]},
    "nettle": {"name": "Nettle", "says": "twin blades", "zones": [["Coat", ["coat", "mantle"]], ["Scarf", ["scarf"]]],
               "blade": ["143a3a", "2f8a72", "7ad8a4", "d4fbd0", "ffffff"], "ghost": ["8a54c4", "5f3a90", "43286a"], "arm": "twins", "show": ["#643e92", "#64a03c"]},
    "mira": {"name": "Mira", "says": "duellist, red ponytail", "zones": [["Coat", ["coat"]], ["Scarf", ["scarf"]]],
             "blade": ["123a3c", "1f8a7a", "5fd8c0", "c8fff0", "ffffff"], "ghost": ["2f8e84", "1b6460", "114240"], "arm": "spear", "show": ["#2f8e84", "#c8b48c"]},
    "bram": {"name": "Bram", "says": "smith", "zones": [["Tabard", ["tabard", "coat"]], ["Cloak", ["mantle", "lining"]]],
             "blade": ["4a2c10", "a0622a", "e0a53c", "ffe9a8", "ffffff"], "ghost": ["8a6642", "64462c", "48301e"], "arm": "hammer", "show": ["#3c7044", "#64462c"]},
    "ysa": {"name": "Ysa", "says": "witch, wide hat", "zones": [["Robe", ["coat", "mantle", "hat", "tabard"]], ["Lining", ["lining", "scarf"]]],
            "blade": ["2a1250", "6a34b0", "b478f0", "ecd0ff", "ffffff"], "ghost": ["7e62a8", "543a80", "38245c"], "arm": "scythe", "show": ["#543a80", "#2c8c6e"]},
    "rook": {"name": "Rook", "says": "storm hand", "zones": [["Jacket", ["coat", "lining"]], ["Fleece", ["fleece"]]],
             "blade": ["12306e", "2f86f0", "6cc8ff", "c4f2ff", "ffffff"], "ghost": ["2f86f0", "1c50c8", "12306e"], "arm": "storm", "show": ["#ae421c", "#ead8bc"]},
    "vesper": {"name": "Vesper", "says": "shadow blade", "zones": [["Cape and scarf", ["cape", "lining"]], ["Tunic", ["tunic"]]],
               "blade": ["241468", "6a56e4", "8cb8ff", "d4f8ff", "ffffff"], "ghost": ["6a56e4", "4a34b0", "241468"], "arm": "star", "show": ["#6a50c0", "#20505c"]}}

# What the hero holds: names of starters/side-action/game/arms.json, how they fight stands in armory.gd and kitchen.gd. The order is that of page/arms.png (arms.py strip=).
ARMS = {
    "saber": {"name": "Sword", "says": "three quick cuts"}, "great": {"name": "Bell sword", "says": "slow, and the floor shakes"}, "twins": {"name": "Twin daggers", "says": "six cuts in a row"},
    "spear": {"name": "Spear", "says": "long, keeps them away"}, "hammer": {"name": "Hammer", "says": "two blows, the strongest"}, "scythe": {"name": "Scythe", "says": "pulls them to you"},
    "pencil": {"name": "Giant pencil", "says": "Remi's own"},
    "storm": {"name": "Storm hand", "says": "lightning, no steel"}, "star": {"name": "Light blade", "says": "shadows and stars"}}
GUNS = {
    "pistol": {"name": "Pistol", "says": "quick and straight"}, "scatter": {"name": "Scattergun", "says": "five at once, near"},
    "rifle": {"name": "Light rifle", "says": "slow, goes through them"}, "whirl": {"name": "Rapid gun", "says": "never stops"}}

# A slider goes from 0 to 100; 50 is the number we tested. at: the numbers at 0, 50 and 100, straight lines between them.
FEEL = {
    "jump": {"name": "Jump", "low": "small hops", "high": "over the house", "at": {"jump_height": [84.0, 138.0, 192.0], "kick_height": [84.0, 116.0, 146.0]}},
    "air": {"name": "In the air", "low": "floaty", "high": "snappy", "at": {"rise_steps": [30, 20, 14], "fall_ratio": [1.0, 1.5, 2.1], "apex_part": [0.4, 0.5, 0.9]}},
    "speed": {"name": "Speed", "low": "a stroll", "high": "a storm", "at": {"run_speed": [3.5, 5.75, 8.5], "dash_speed": [7.0, 10.0, 13.0], "kick_speed": [5.0, 6.6, 8.4]}},
    "blow": {"name": "Weight of a blow", "low": "a feather", "high": "a hammer", "at": {"BLOW": [0.35, 1.0, 1.9]}},
    "shake": {"name": "Shake", "low": "calm", "high": "an earthquake", "at": {"SHAKE": [0.0, 1.0, 2.0]}}}

# The hero's body and all of his moving that no slider changes: way.js plays it, tests/test_remi.gd compares it with the kit.
BODY = {"w": 28, "h": 72, "run_steps": 5, "stop_steps": 4, "air_steps": 6, "air_stop": 8, "fall_max": 15.0, "jump_cut": 0.35, "coyote": 6, "buffer": 6, "corner": 11,
        "dash_steps": 18, "air_dash_steps": 14, "dash_rest": 4, "air_dashes": 1, "wall_slide": 3.3, "wall_reach": 8, "kick_lock": 7, "apex": 4}

# A pose of the hero: every channel of DrwMoves with its limits, one pair for a number, more for a place. Lengths in his own measure, y down, degrees.
POSE = {"hip": [[-1.5, 1.5], [-1.9, -0.1]], "lean": [[-180, 180]], "curl": [[-90, 90]], "twist": [[-1.5, 1.5]], "stretch": [[0.7, 1.4]], "neck": [[-90, 90]], "look": [[-90, 90]],
        "hand_n": [[-1, 1], [-1, 1]], "hand_f": [[-1, 1], [-1, 1]], "bend_n": [[-1, 1]], "bend_f": [[-1, 1]], "grip": [[0, 1]], "blade": [[-900, 900]], "reach": [[0.3, 1.2]],
        "spin": [[-720, 720]], "air": [[0, 1]], "foot_n": [[-1.8, 1.8], [-1.8, 0], [-90, 150]], "foot_f": [[-1.8, 1.8], [-1.8, 0], [-90, 150]], "wind": [[-60, 60], [-60, 60]]}
# How he gets to a pose: the words of DrwMove.eased, and what they mean.
EASES = {"both": "Soft", "out": "Quick, then soft", "in": "Slow, then quick", "linear": "Even", "snap": "All at once", "over": "Too far and back", "slow": "Very soft", "flow": "Without a stop"}

# The yard: the room of the starter with coins in it. Its light can also be reached over the left wall, so it is no beginning here. Whoever leaves it as it is gets the tests of the starter as they are (tools/remi.gd).
YARD = [
    "############################################################", *["#..........................................................#"] * 4,
    "#.....................................d....................#", *["#..........................................................#"] * 2,
    "#...................................ooo.....ooo............#", "#..........................................f...............#",
    "#..............................########################....#", "#..............................########################....#",
    "#............o...................w...l.......w...l....#....#", "#............G........................................#....#",
    "#..........------.....................................#....#", "#...........l.........................................#....#",
    "#.....................................................#....#", "#.....a..............ooo...b..........c......h.......e.....#",
    "#........................................................--#", "#..............................ooo.........................#",
    "#...............................#..........................#".replace("...#...", ".###...", 1), "#...P..........................###.......f........f........#",
    "############################################################", "############################################################"]


def room(*puts):
    """A room out of blocks: (sign, x, y) or (sign, x, y, wide, high), counted from the upper left corner; walls, ground and air are there."""
    rows = [list("#" * 60)] + [list("#" + "." * 58 + "#") for _ in range(21)] + [list("#" * 60) for _ in range(2)]
    for sign, x, y, *size in puts:
        for j in range(size[1] if len(size) > 1 else 1):
            for i in range(size[0] if size else 1):
                rows[y + j][x + i] = sign
    return ["".join(r) for r in rows]


def roof(*puts):
    """A long roof under an open sky, out of blocks. No block in the line of the ground: a gap."""
    rows = [list("#" + "." * 118 + "#") for _ in range(22)] + [list("#" * 120) for _ in range(2)]
    for sign, x, y, *size in puts:
        for j in range(size[1] if len(size) > 1 else 1):
            for i in range(size[0] if size else 1):
                rows[y + j][x + i] = sign
    return ["".join(r) for r in rows]


def halls(*puts):
    """A castle: 6 x 2 pictures of 20 x 12 signs, every one shut. door(x, y): an opening in the wall to the picture on its left, in the upper (0) or lower (1) row. The rest is blocks as in room(); "." takes away."""
    rows = [list("#" * 120) for _ in range(24)]
    for y in [*range(1, 10), *range(13, 22)]:
        for x in range(120):
            rows[y][x] = "#" if x % 20 in (0, 19) else "."
    for sign, x, y, *size in puts:
        for j in range(size[1] if len(size) > 1 else 1):
            for i in range(size[0] if size else 1):
                rows[y + j][x + i] = sign
    return ["".join(r) for r in rows]


def door(x, y):
    return (".", x * 20 - 1, y * 12 + 6, 2, 4)


def drawn(kind, marks="1-9"):
    """The room of a starter without the marks of its bot. It is read from there, so whoever leaves it as it is gets the tests of the starter as they are."""
    text = (HERE.parent.parent / "starters" / kind / "game/data.gd").read_text().split("const ROOM: Array[String] = [\n")[1].split("]\n")[0]
    return [re.sub("[%s]" % marks, ".", line.strip().strip('",')) for line in text.splitlines()]


def roofs():
    return drawn("run-shoot")


def start(name, says, rows, look, mood, time, tune, feel=None, main="own", second="own"):
    return {"name": name, "says": says, "game": {"hero": {"look": look, "main": main, "second": second}, "world": {"mood": mood, "time": time},
            "feel": {k: (feel or {}).get(k, 50) for k in FEEL}, "sound": {"tune": tune, "music": 6, "loud": 8}, "room": rows}}


# Whole small games to begin with. The first one is what everybody meets first: run right, jump, one foe, and there is the light.
# tests/page.test.js finds a way through each, tests/godot/test_remi.gd wins each in the real game.
def starts():
    return {
        "steps": start("First steps", "one foe, and the light at the end", room(
            ("P", 4, 21), ("a", 7, 17), ("b", 12, 17), ("#", 14, 21, 5), ("#", 19, 20, 6), ("o", 15, 19, 3), ("o", 20, 18, 4), ("c", 31, 17), ("f", 36, 21),
            ("#", 44, 21, 3), ("#", 47, 20, 3), ("#", 50, 19, 9), ("o", 48, 18), ("o", 50, 17, 2), ("G", 55, 18)), "remi", "mist", "morning", "run"),
        "climb": start("The climb", "up and up, plank after plank", room(
            ("P", 5, 21), ("b", 10, 16), ("#", 12, 20, 5), ("-", 19, 17, 7), ("o", 21, 16, 3), ("-", 29, 14, 7), ("o", 31, 13, 3), ("#", 39, 11, 9), ("f", 44, 10),
            ("-", 30, 8, 6), ("o", 31, 7, 3), ("-", 20, 5, 7), ("o", 22, 4, 3), ("#", 8, 5, 9), ("w", 11, 6), ("G", 11, 4), ("o", 30, 21, 5), ("o", 50, 21, 5)),
            "nettle", "lilac", "night", "pond", {"air": 35, "jump": 60}),
        "coins": start("Coin run", "fast, with fifty coins on the way", room(
            ("P", 3, 21), ("o", 8, 21, 6), ("#", 16, 21, 2), ("o", 15, 18, 4), ("^", 20, 21, 2), ("o", 19, 17, 4), ("o", 24, 21, 4), ("-", 29, 18, 6), ("o", 29, 17, 6), ("o", 29, 21, 6), ("^", 37, 21, 3), ("o", 36, 17, 5),
            ("#", 42, 20, 3, 2), ("o", 42, 19, 3), ("^", 46, 21, 2), ("o", 45, 16, 4), ("#", 49, 19, 3, 3), ("o", 49, 18, 3), ("o", 53, 21, 3), ("o", 11, 18, 2), ("G", 57, 21)), "wanderer", "meadow", "noon", "run", {"speed": 72, "shake": 35}),
        "hall": start("Hall of hammers", "five foes, and heavy blows", room(
            ("P", 4, 21), ("c", 11, 17), ("f", 15, 21), ("#", 21, 19, 12, 3), ("f", 28, 18), ("f", 38, 21), ("-", 35, 15, 9), ("o", 37, 14, 5), ("f", 44, 21), ("#", 48, 20, 3, 2), ("#", 51, 18, 8, 4), ("f", 53, 17), ("G", 57, 17),
            ("w", 24, 1), ("w", 40, 1), ("h", 30, 15)), "tin", "ember", "evening", "clock", {"blow": 78, "shake": 65}),
        "long": start("The long way", "over the roof and back, for good jumpers", room(
            ("P", 4, 21), ("a", 6, 17), ("o", 21, 17, 3), ("b", 27, 17), ("#", 31, 20, 3, 2), ("o", 31, 19, 3), ("c", 37, 17), ("f", 41, 21), ("h", 44, 17), ("f", 50, 21), ("e", 52, 17), ("-", 57, 18, 2),
            ("#", 31, 10, 24, 2), ("#", 54, 10, 1, 9), ("w", 33, 12), ("l", 37, 12), ("w", 45, 12), ("l", 49, 12), ("f", 43, 9), ("o", 44, 8, 3), ("o", 36, 8, 3), ("d", 36, 5),
            ("-", 20, 12, 5), ("o", 21, 11, 3), ("#", 1, 12, 14), ("l", 11, 13), ("G", 6, 11)), "wanderer", "mist", "evening", "run")}


TUNES = {
    "run": {"name": "Run to the light", "says": "quick, a harp and a horn"}, "pond": {"name": "Moonlit pond", "says": "slow and round"},
    "clock": {"name": "The clockwork", "says": "it ticks, it hurries"},
    "bridge": {"name": "Two on the bridge", "says": "drums and a flute"}, "none": {"name": "No tune", "says": "only steps and blows"}}

# Own sounds: when one hears it, of what kind it is (the making: godot/sounds.gd), and the four dials, 0 to 100, 50 is the middle.
NOISES = {"jump": "Jump", "land": "Landing", "step": "Step", "dash": "Dash", "swing": "Swing", "hit": "A hit", "hurt": "He is hurt", "fall": "A foe falls",
          "coin": "Coin", "light": "The light", "start": "Start"}
KINDS = {"chirp": "Chirp", "round": "Round", "zap": "Zap", "thump": "Thump", "puff": "Puff", "bell": "Bell", "string": "String", "knock": "Knock", "notes": "Notes", "crunch": "Crunch"}
DIALS = {"high": ["Pitch", "deep", "high"], "long": ["Length", "short", "long"], "slide": ["Slide", "it falls", "it rises"], "rough": ["Edge", "soft", "rough"]}

# The kinds of game. since: the number that a remi.json of this kind carries, so that an older page leaves it alone instead of breaking it. A kind without a room
# has a road with dials: 0 none, 50 as tested (GameRoad.MANY 1.0), 100 twice as often. starts: beginnings of its own.
GAMES = {
    "side-action": {"name": "Find the light", "says": "a room, foes, and a way to the light", "since": 1, "room": True, "canvas": "Your game. Arrows walk, Z or space jumps, X hits, V hits hard, C dashes, F guards.", "keys": "Arrows walk, Z or space jumps, X hits, V hits hard, C dashes, F guards"},
    "endless-run": {"name": "Endless run", "says": "he runs by himself, you jump and cut", "since": 2, "room": False, "canvas": "Your game. He runs by himself. Z or space jumps, once more in the air, X cuts, hold it for a great one, V kicks in the air.", "keys": "He runs by himself. Z or space jumps, once more in the air, X cuts, hold it for a great one, V kicks in the air",
        "road": {"foes": ["Foes", "nobody", "a crowd"], "boxes": ["Boxes", "a free way", "boxes everywhere"], "spikes": ["Spikes", "none", "take care"], "holes": ["Holes", "firm ground", "one after another"], "coins": ["Coins", "none", "a rain of gold"]},
        "starts": {
            "sunny": {"name": "Sunny wood", "says": "a light way with a few boxes", "game": {"hero": {"look": "remi"}, "world": {"mood": "meadow", "time": "noon"}, "sound": {"tune": "run"}, "road": {"foes": 25, "boxes": 50, "spikes": 25, "holes": 50, "coins": 60}}},
            "evening": {"name": "Red evening", "says": "fast, and many to cut", "game": {"hero": {"look": "tin"}, "world": {"mood": "ember", "time": "evening"}, "sound": {"tune": "clock"}, "road": {"foes": 85, "boxes": 65, "spikes": 45, "holes": 45, "coins": 45}}},
            "gold": {"name": "Night of coins", "says": "gold on every step", "game": {"hero": {"look": "nettle"}, "world": {"mood": "mist", "time": "night"}, "sound": {"tune": "pond"}, "road": {"foes": 20, "boxes": 35, "spikes": 35, "holes": 60, "coins": 100}}}}}}


def shooting():
    """Run and shoot. wide, open: its room is longer than the others and has the sky above; where no block lies in the line of the ground, there is a gap. signs: what else
    can be drawn in it, or is another one here; most: how many of them. gun: dials beside those of FEEL, how many times the tested number at 0, 50 and 100 (TIMES in
    starters/run-shoot/game/kitchen.gd). The first of its starts is what one meets who picks this kind."""
    return {
        "name": "Run and shoot", "says": "over wet roofs, and at the end something big", "since": 3, "room": True, "wide": 120, "open": True,
        "canvas": "Your game. Arrows walk and point, eight ways. Z or space jumps, X shoots, hold it for a big one, C dashes, F guards.",
        "keys": "Arrows walk and point, Z or space jumps, X shoots, hold it for a big one, C dashes, F guards",
        "signs": {"f": ["kettle", "Kettle", "spits three sparks: jump or duck"], "y": ["flyer", "Flyer", "drops sparks from above: shoot upwards"], "r": ["stove", "Stove", "runs at him: jump over it"],
                  "B": ["boiler", "The big one", "the light is cold until it falls"]},
        "most": {"f": 12, "y": 8, "r": 6, "B": 1},
        "gun": {"power": ["Weight of a shot", "a pea", "a cannon ball", [0.5, 1.0, 2.5]], "rate": ["How fast he shoots", "one by one", "a hailstorm", [0.5, 1.0, 1.8]], "kick": ["Kick of the gun", "none", "it throws him", [0.0, 1.0, 2.2]],
                "sparks": ["Speed of their sparks", "they drift", "they whistle", [0.6, 1.0, 1.6]], "boss": ["The big one", "a small pot", "it never ends", [0.3, 1.0, 2.0]]},
        "starts": {
            "roofs": start("Over the roofs", "rain, kettles, and a boiler behind the last chimney", roofs(), "tin", "mist", "night", "run"),
            "yard": start("Steam yard", "stoves that run at you, in the last red light", roof(
                ("P", 4, 21), ("a", 6, 21), ("#", 12, 20, 2, 2), ("f", 21, 21), ("c", 15, 21), ("o", 12, 18, 2), ("r", 33, 21), ("d", 26, 21), ("#", 39, 20, 2, 2), ("-", 44, 18, 8), ("o", 45, 17, 6), ("l", 46, 19), ("l", 50, 19),
                ("b", 45, 21), ("y", 51, 14), ("f", 54, 21), ("^", 58, 21, 3), ("o", 58, 17, 3), ("#", 63, 19, 6, 3), ("f", 67, 18), (".", 71, 22, 4, 2), ("o", 71, 18, 4), ("r", 84, 21), ("y", 80, 14), ("#", 89, 20, 2, 2),
                ("B", 104, 21), ("G", 114, 21)), "wanderer", "ember", "evening", "clock"),
            "chimney": start("Up the chimney", "from roof to roof, higher and higher", roof(
                ("P", 5, 21), ("a", 7, 21), ("f", 21, 21), ("c", 12, 21), ("#", 26, 18, 9, 4), ("o", 28, 17, 4), ("d", 23, 21), ("-", 37, 14, 6), ("o", 38, 13, 4), ("b", 30, 17), ("y", 38, 7), ("#", 45, 11, 9, 2), ("f", 52, 10),
                ("#", 47, 13, 2, 9), ("#", 60, 9, 59, 2), ("o", 55, 8, 3), ("r", 74, 8), ("y", 80, 3), ("#", 84, 7, 3, 2), ("o", 84, 6, 3), ("B", 103, 8), ("G", 114, 8), ("#", 66, 11, 2, 11), ("f", 58, 21), ("o", 51, 21, 6)),
                "nettle", "lilac", "night", "pond", {"jump": 55})}}


def castle():
    """A castle: skills lie in its rooms. halls: dials beside those of FEEL, how many times the tested number at 0, 50 and 100 (TIMES in starters/castle/game/halls.gd).
    body: what he has here beside BODY, and which letter gives him which skill: with that the way finder knows what he can do, and when."""
    return {
        "name": "Castle", "says": "joined rooms, wings and claws to find, and a light behind them", "since": 4, "room": True, "wide": 120,
        "canvas": "Your game. Arrows walk, Z or space jumps, X hits, V hits hard, C dashes, F guards. Find the wings and the claws.",
        "keys": "Arrows walk, Z or space jumps, X hits, V hits hard, C dashes, F guards. Wings and claws lie in the castle",
        "signs": {"f": ["foe", "Clock", "swings its key: step back, then hit"], "y": ["flyer", "Umbrella", "dives at him: hit it on its way"],
                  "j": ["wings", "Wings", "who has them jumps twice"], "k": ["claws", "Claws", "who has them climbs walls"], "s": ["seat", "Seat", "heals him, and here he wakes"]},
        "most": {"f": 12, "y": 8, "j": 1, "k": 1, "s": 6},
        "halls": {"wings": ["Second jump", "a flutter", "up to the roof", [0.55, 1.0, 1.7]], "foes": ["Health of the foes", "made of paper", "made of iron", [0.4, 1.0, 2.2]], "harm": ["How hard they hit", "a tap", "it hurts", [0.5, 1.0, 2.0]],
                  "flyers": ["How fast umbrellas dive", "they float", "like a hawk", [0.6, 1.0, 1.5]]},
        "body": {"air_jumps": 1, "air_jump_height": 110.0, "skills": {"j": "air_jump", "k": "wall"}},
        "starts": {
            "castle": start("The old castle", "wings, then claws, then back to the light", drawn("castle", "1-9A-F"), "wanderer", "lilac", "evening", "pond"),
            "well": start("Down the well", "deep down lie the claws, and the light is up here", halls(
                (".", 19, 1, 2, 9), ("P", 4, 9), ("a", 5, 9), ("#", 33, 5, 6, 6), ("G", 36, 4), ("#", 28, 1, 1, 5), ("o", 22, 8, 3), ("w", 9, 1), ("l", 24, 1), (".", 14, 10, 4, 3), ("b", 12, 9), (".", 19, 10, 14, 2),
                ("#", 13, 13, 1, 5), ("#", 18, 13, 1, 5), door(1, 1), ("f", 32, 21), ("c", 23, 21), ("l", 6, 13), ("o", 2, 21, 3), ("w", 30, 13), door(2, 1), ("^", 46, 21, 3), ("o", 46, 17, 3), ("s", 42, 21), ("y", 54, 16),
                door(3, 1), ("f", 66, 21), ("#", 72, 20, 3, 2), ("k", 73, 19), ("w", 64, 13), ("l", 70, 13), (".", 76, 10, 3, 3), ("o", 62, 9, 12), ("y", 68, 4)), "tin", "ember", "evening", "clock"),
            "towers": start("Two towers", "first the wings, then up to the light", halls(
                (".", 1, 10, 18, 3), (".", 61, 10, 18, 3), ("P", 24, 21), ("a", 26, 21), door(1, 1), (".", 39, 13, 2, 9), door(3, 1), ("w", 30, 13), ("l", 46, 13), ("f", 48, 21), ("c", 43, 21), ("#", 34, 20, 3, 2), ("o", 34, 18, 3),
                ("s", 63, 21), ("-", 62, 17, 5), ("#", 70, 8, 5, 14), ("G", 72, 7), ("o", 63, 15, 3), ("y", 66, 6),
                ("-", 3, 18, 5), ("-", 9, 14, 5), ("f", 11, 13), ("-", 3, 10, 5), ("#", 11, 7, 8, 1), ("j", 14, 6), ("o", 4, 8, 3), ("y", 8, 4), (".", 19, 3, 2, 4), (".", 39, 1, 2, 9), ("o", 24, 9, 6), ("o", 44, 9, 6), ("l", 28, 1), ("w", 50, 1)),
                "nettle", "mist", "evening", "run", {"air": 45})}}


def duel():
    """One against one, by the rules of kit/fight. No room to draw: a stage. bout: dials beside those of FEEL, how many times the tested number at 0, 50 and 100
    (TIMES in starters/duel/game/bout.gd); rival is no such number, it is how well he fights, 1 to 5 (RIVAL there)."""
    def begins(name, says, look, mood, time, tune, bout, feel=None):
        game = {"hero": {"look": look}, "world": {"mood": mood, "time": time}, "sound": {"tune": tune}, "bout": dict(zip(("rival", "health", "harm", "clock", "stage"), bout))}
        return {"name": name, "says": says, "game": {**game, "feel": feel} if feel else game}
    return {
        "name": "Duel", "says": "guard, strike, two rounds", "since": 5, "room": False,
        # moves of the kit that a duel hero has no pictures of (he fights with other ones): the panel Moves does not offer them
        "without": ["run", "start", "turn", "skid", "land_hard", "wall_slide", "dash_end", "sword_1", "sword_2", "sword_3", "sword_up", "sword_final", "sword_air_2", "sword_air_3", "sword_down", "hurt", "ko"],
        "canvas": "Your game. Arrows walk and jump. X cuts, C cuts hard, F guards, V throws, or kicks in the air.",
        "keys": "Arrows walk and jump. X cuts, C cuts hard, F guards, V throws, or kicks in the air",
        "bout": {"rival": ["The rival", "a beginner", "a master", [1, 2, 5]], "health": ["Health", "one good cut", "it takes long", [0.4, 1.0, 2.0]], "harm": ["Damage", "a tap", "it hurts", [0.5, 1.0, 1.8]],
                 "clock": ["Time of a round", "20 seconds", "100 seconds", [0.34, 1.0, 1.67]], "stage": ["Width of the stage", "a plank", "a wide bridge", [0.5, 1.0, 1.12]]},
        "starts": {
            "bridge": begins("Moon bridge", "a calm rival, time to learn the guard", "wanderer", "mist", "night", "bridge", (25, 50, 50, 65, 50)),
            "even": begins("Two of a kind", "a rival who guards and answers", "tin", "ember", "evening", "bridge", (70, 50, 50, 50, 50)),
            "plank": begins("On the plank", "a master, little room, and every cut counts", "nettle", "lilac", "night", "clock", (100, 30, 60, 30, 10))}}


GAMES["run-shoot"] = shooting()
GAMES["castle"] = castle()
GAMES["duel"] = duel()

SIGNS = {"#": ["block", "Block", "solid ground and walls"], "-": ["plank", "Plank", "jump through it from below"], "^": ["spikes", "Spikes", "they hurt"],
         "o": ["coin", "Coin", "to be collected"], "f": ["foe", "Foe", "wants a fight"], "P": ["start", "Start", "here the hero begins"], "G": ["light", "The light", "here the game is won"],
         ".": ["air", "Rubber", "takes away"]}


def moves():
    out = json.loads((HERE / "moves.json").read_text())
    for move in out.values():
        for key in move["keys"]:
            for channel, v in key["pose"].items():
                held = [min(max(n, low), high) for n, (low, high) in zip(v if isinstance(v, list) else [v], POSE[channel])]
                key["pose"][channel] = held if isinstance(v, list) else held[0]
    for name in [n for n, move in out.items() if "kind" in move]:      # only one kind of game has them
        move = out.pop(name)
        GAMES[move.pop("kind")].setdefault("moves", {})[name] = move
    return out


def main():
    every = moves()
    data = {
        "about": "Written by tools/make_choices.py. Change it there.", "version": 7, "arms": ARMS, "guns": GUNS, "things": {"since": 6, "most": 6, "px": 64}, "games": GAMES,
        "name": {"first": "Little Lantern", "most": 24, "signs": "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 .,:!?-+/'"},
        "heroes": HEROES, "colours": {k: {"name": n, "ramp": r} for k, (n, r) in COLOURS.items()},
        "moods": {k: {"name": v[0]} for k, v in MOODS.items()},
        "times": {k: {"name": v[0], "sun": v[7], "high": v[8]} for k, v in TIMES.items()},
        "worlds": {m: {t: world(m, t) for t in TIMES} for m in MOODS},
        "feel": FEEL, "body": BODY, "tunes": TUNES, "noises": NOISES, "kinds": KINDS, "dials": DIALS, "signs": SIGNS, "pose": POSE, "eases": EASES, "keys": 16, "moves": every,
        "room": {"wide": 60, "high": 24, "tile": 24, "picture": [480, 270], "hidden": "abchdelw", "coins": 99, "foes": 12, "first": starts()["steps"]["game"]["room"], "starter": YARD}, "starts": starts(),
        "first": {"hero": {"look": "remi", "main": "own", "second": "own"}, "world": {"mood": "mist", "time": "morning"},
                  "feel": {k: 50 for k in FEEL}, "sound": {"tune": "run", "music": 6, "loud": 8}}}
    for s in data["starts"].values():
        assert all(len(r) == 60 for r in s["game"]["room"]) and len(s["game"]["room"]) == 24, [len(r) for r in s["game"]["room"]]
    for s in [*GAMES["run-shoot"]["starts"].values(), *GAMES["castle"]["starts"].values()]:
        assert all(len(r) == 120 for r in s["game"]["room"]) and len(s["game"]["room"]) == 24, [len(r) for r in s["game"]["room"]]
    dense = data.pop("moves")                            # many numbers: one line for each move
    flat = lambda table, by: "{\n" + ",\n".join('%s"%s": %s' % (by, k, json.dumps(v, separators=(",", ":"))) for k, v in table.items()) + "\n" + by[:-1] + "}"
    own = {k: g["moves"] for k, g in GAMES.items() if "moves" in g}
    data["games"] = {k: dict(g, moves="<%s>" % k) if k in own else g for k, g in GAMES.items()}
    text = json.dumps(data, indent=1)[:-2] + ',\n "moves": {\n' + ",\n".join('  "%s": %s' % (k, json.dumps(v, separators=(",", ":"))) for k, v in dense.items()) + "\n }\n}"
    for k, table in own.items():
        text = text.replace('"<%s>"' % k, flat(table, "    "))
    (pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else HERE / "choices.json").write_text(text + "\n")


main()
