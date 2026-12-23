class_name BngKinds
extends RefCounted
## What each kind of blast is made of, as data. Six blasts, and four small helpers: a puff, a trail behind what flies burning, and two that go round for ever, a flame and a plume.
## Change a number, then bake again:  godot --headless -s kit/bang/tools/bake.gd -- kind=fuel
##
## Lengths are parts of `size` (px from the middle of the picture to its edge), times are parts of its life, 0 to 1.
##   size      px it is baked for; also: other sizes of pixels. A game that needs one more bakes it: a picture of pixels is never stretched
##   at        where it goes off, from the upper edge: 1 the middle, 1.7 near the lower edge. floor: nothing is painted below this line
##   steps     how long each picture stays, in steps of the game. loop: it goes round
##   thin      from when on the smoke gets thin. flash: from which to which degree its spikes point (-90 is up); none: no flash
##   ramps     names of RAMPS: fire (from hot to cold), smoke (from light to dark), and earth or dust for the crowds that say "of": 1
##   light     px it lights up around it, colour; shake 0..1; wind: how hard it pushes the air; scorch: half width of the mark on the floor
##   crowds    groups of balls: n how many; fan from, to in degrees; far how far they fly; r radius; late they are born one after the other;
##             grow time until they are out; small their size at birth; rise, fall, wide where they drift; tall stretches the fan, peak lets its middle fly farthest; hot heat at
##             birth, cool how fast it goes; z in front or behind, deep how mixed; tail a streak of so many balls, step the time between two of them; gone when they are burnt out; free they need not hang on the cloud;
##             fade they get thin with their age, not small; from when the first is born; breaks when a tail falls apart into drops; tongue: a tail that is wide below;
##             root how thick a tail is where it began, 1 as its head
##   whole     until when it is one piece; clear: how far one looks through its dark places (painted); column: smoke that is torn above and has no line; bare: it has no line round it; sway: it bends; foot: how round it is below; flows: long smooth folds, water
const RAMPS: Dictionary = {
	"fire": ["ffffff", "fff6c8", "ffe06a", "ffb038", "f87828", "d84a24", "982c28", "5a2030"],
	"foam": ["ffffff", "f4feff", "dcf6fc", "b8e6f4", "8accea", "5cacd8", "3a86bc", "2a6498"],
	"smoke": ["a49a9c", "7c727a", "585060", "3e3846", "2a2632"],
	"soot": ["84767c", "5c505c", "403846", "2c2834", "1e1c26"],
	"steel": ["c4ccd0", "98a2ac", "6e7886", "4c5464", "343a4a"],
	"sea": ["b8e6f4", "6cb8dc", "3a86bc", "28608f", "1c4168"],
	"earth": ["c89c68", "9c7048", "744e38", "50342e", "342428"],
	"dust": ["dcc8a8", "b8a084", "907a68", "685852", "483e40"]}
const LONG: Array = [2, 2, 2, 2, 2, 3, 3, 3, 3, 3, 4, 4, 4, 4, 4, 4, 5, 5, 5, 5, 6, 6, 6, 6]
const QUICK: Array = [2, 2, 2, 2, 2, 2, 2, 2, 3, 3, 3, 3, 3, 3, 3, 3, 4, 4, 4, 4, 4, 5, 5, 5]
const SHORT: Array = [2, 2, 2, 2, 2, 2, 3, 3, 3, 3, 3, 4, 4, 4]

const ALL: Dictionary = {
	"fuel": {"size": 64, "also": [40], "at": 1.7, "floor": 1.84, "steps": LONG, "thin": 0.52, "flash": [-190, 10], "ramps": ["fire", "soot", "dust"], "light": 190, "shake": 0.8, "wind": 4.0, "scorch": 0.62, "crowds": [
		{"n": 10, "fan": [-158, -22], "far": [0.42, 0.66], "r": [0.21, 0.28], "late": 0.01, "rise": 0.7, "tall": 1.1, "wide": 0.15, "hot": 1.12, "cool": 1.6, "deep": 0.25},
		{"n": 13, "fan": [-155, -25], "far": [0.62, 0.86], "r": [0.12, 0.19], "late": 0.015, "rise": 0.7, "tall": 1.1, "hot": 1.08, "cool": 1.75, "deep": 0.3},
		{"n": 12, "fan": [-150, -30], "far": [0.15, 0.6], "r": [0.17, 0.23], "late": 0.015, "rise": 0.5, "hot": 1.12, "cool": 1.55, "z": -0.05},
		{"n": 10, "fan": [-180, 0], "far": [0.1, 0.55], "r": [0.13, 0.2], "late": 0.015, "rise": 0.22, "tall": 0.6, "hot": 1.1, "cool": 1.7},
		{"n": 18, "fan": [-183, 3], "far": [0.4, 0.82], "r": [0.05, 0.11], "late": 0.015, "tall": 0.1, "hot": 0.95, "cool": 2.0, "z": 0.05},
		{"n": 7, "fan": [-160, -20], "far": [0.95, 1.2], "tall": 1.3, "r": [0.036, 0.056], "hot": 1.05, "cool": 1.6, "tail": 18, "fall": 1.6, "gone": 0.36, "root": 2.2, "free": true}]},
	"ground": {"size": 64, "also": [40], "at": 1.78, "floor": 1.84, "steps": QUICK, "thin": 0.42, "flash": [-170, -10], "ramps": ["fire", "smoke", "earth"], "light": 130, "shake": 0.5, "wind": 3.0, "scorch": 0.5, "crowds": [
		{"n": 10, "fan": [-155, -25], "far": [0.3, 0.7], "r": [0.15, 0.23], "rise": 0.35, "hot": 1.12, "cool": 2.0, "deep": 0.2},
		{"n": 7, "fan": [-180, 0], "far": [0.05, 0.3], "r": [0.14, 0.2], "rise": 0.3, "hot": 1.15, "cool": 1.8, "deep": 0.2},
		{"n": 24, "fan": [-126, -54], "far": [0.75, 1.4], "peak": 0.25, "r": [0.05, 0.1], "small": 0.8, "late": 0.03, "grow": 0.2, "fall": 1.7, "wide": 0.4, "hot": -0.4, "cool": 0.0, "of": 1, "z": -0.12, "deep": 0.2, "tail": 9, "step": 0.018, "breaks": 0.06},
		{"n": 30, "fan": [-135, -45], "far": [0.6, 1.5], "r": [0.022, 0.06], "small": 1.0, "late": 0.03, "grow": 0.2, "fall": 1.9, "hot": -0.4, "cool": 0.0, "of": 1, "deep": 0.3, "tail": 4, "step": 0.03, "breaks": 0.0, "gone": 0.72, "free": true},
		{"n": 26, "fan": [-182, 2], "far": [0.3, 0.88], "r": [0.05, 0.1], "late": 0.03, "tall": 0.2, "rise": 0.1, "hot": -0.4, "cool": 0.0, "of": 1, "z": 0.04, "deep": 0.25}]},
	"air": {"size": 64, "also": [40], "at": 1.0, "steps": QUICK, "thin": 0.42, "flash": [0, 360], "ramps": ["fire", "smoke", "dust"], "light": 170, "shake": 0.45, "wind": 2.0, "crowds": [
		{"n": 11, "fan": [0, 360], "far": [0.3, 0.5], "r": [0.18, 0.26], "rise": 0.12, "hot": 1.12, "cool": 1.75, "deep": 0.25},
		{"n": 15, "fan": [0, 360], "far": [0.5, 0.72], "r": [0.1, 0.17], "late": 0.02, "rise": 0.12, "hot": 1.08, "cool": 2.0, "deep": 0.3},
		{"n": 6, "fan": [0, 360], "far": [0.0, 0.25], "r": [0.2, 0.26], "rise": 0.1, "hot": 1.2, "cool": 1.6, "z": -0.05},
		{"n": 9, "fan": [0, 360], "far": [0.8, 1.0], "r": [0.028, 0.048], "hot": 1.0, "cool": 1.3, "tail": 18, "fall": 0.6, "gone": 0.55, "root": 2.2, "free": true}]},
	"metal": {"size": 56, "also": [36], "at": 1.2, "steps": QUICK, "thin": 0.34, "flash": [0, 360], "ramps": ["fire", "steel", "dust"], "light": 170, "shake": 0.5, "wind": 2.0, "crowds": [
		{"n": 9, "fan": [0, 360], "far": [0.2, 0.42], "r": [0.15, 0.23], "rise": 0.3, "hot": 1.25, "cool": 2.4, "deep": 0.25},
		{"n": 5, "fan": [0, 360], "far": [0.0, 0.2], "r": [0.18, 0.24], "rise": 0.3, "hot": 1.3, "cool": 2.2},
		{"n": 14, "fan": [0, 360], "far": [0.4, 0.62], "r": [0.08, 0.14], "late": 0.02, "rise": 0.35, "hot": 1.1, "cool": 2.6, "deep": 0.3},
		{"n": 22, "fan": [-200, 20], "far": [0.75, 1.25], "r": [0.013, 0.027], "small": 1.0, "hot": 1.4, "cool": 1.35, "tail": 22, "fall": 1.5, "gone": 0.6, "root": 2.2, "free": true}]},
	"water": {"size": 64, "also": [40], "at": 1.84, "floor": 1.84, "steps": QUICK, "thin": 0.6, "whole": 0.3, "clear": 0.45, "flows": true, "ramps": ["foam", "sea", "foam"], "light": 0, "shake": 0.35, "wind": 1.5, "crowds": [
		{"n": 17, "fan": [-122, -58], "far": [0.9, 1.75], "peak": 0.4, "r": [0.03, 0.06], "small": 0.9, "late": 0.03, "fall": 1.9, "wide": 0.5, "hot": 0.82, "cool": 0.42, "grow": 0.26, "deep": 0.25, "tail": 16, "step": 0.02, "root": 3.2, "breaks": 0.3},
		{"n": 8, "fan": [-104, -76], "far": [0.4, 1.05], "peak": 0.3, "r": [0.05, 0.08], "small": 0.8, "late": 0.02, "fall": 1.3, "hot": 0.6, "cool": 0.4, "grow": 0.24, "z": -0.12, "tail": 12, "step": 0.022, "root": 2.6, "breaks": 0.34},
		{"n": 18, "fan": [-160, -20], "far": [0.55, 1.05], "peak": -0.1, "r": [0.022, 0.045], "small": 0.8, "late": 0.02, "fall": 1.5, "hot": 0.95, "cool": 0.5, "grow": 0.22, "deep": 0.3, "tail": 12, "step": 0.018, "root": 2.6, "breaks": 0.24},
		{"n": 30, "fan": [-181, 1], "far": [0.05, 0.88], "r": [0.05, 0.09], "late": 0.05, "tall": 0.12, "hot": 0.95, "cool": 0.5, "z": 0.06},
		{"n": 14, "fan": [-181, 1], "far": [0.2, 0.7], "r": [0.03, 0.05], "from": 0.5, "late": 0.25, "grow": 0.1, "small": 1.0, "tall": 0.5, "fall": 2.0, "hot": 0.95, "cool": 0.6, "z": 0.08, "tail": 5, "step": 0.02},
		{"n": 18, "fan": [-140, -40], "far": [0.8, 1.6], "r": [0.02, 0.045], "small": 1.0, "hot": 1.1, "cool": 0.5, "tail": 12, "fall": 2.6, "gone": 0.7, "grow": 0.26, "free": true}]},
	"small": {"size": 24, "also": [16, 40], "at": 1.15, "steps": SHORT, "thin": 0.42, "flash": [0, 360], "ramps": ["fire", "smoke", "dust"], "light": 60, "shake": 0.12, "wind": 0.8, "crowds": [
		{"n": 7, "fan": [0, 360], "far": [0.3, 0.5], "r": [0.22, 0.32], "rise": 0.25, "hot": 1.12, "cool": 1.9, "deep": 0.3},
		{"n": 3, "fan": [0, 360], "far": [0.0, 0.2], "r": [0.26, 0.34], "rise": 0.2, "hot": 1.2, "cool": 1.8},
		{"n": 6, "fan": [-180, 0], "far": [0.5, 0.7], "r": [0.12, 0.2], "late": 0.03, "rise": 0.25, "hot": 1.0, "cool": 2.1, "deep": 0.3},
		{"n": 6, "fan": [-190, 10], "far": [0.85, 1.05], "r": [0.04, 0.064], "hot": 1.0, "cool": 1.5, "tail": 16, "fall": 0.9, "gone": 0.5, "root": 2.2, "free": true}]},
	"puff": {"size": 16, "at": 1.3, "steps": [3, 3, 3, 4, 4, 5, 5, 6, 6, 6], "thin": 0.35, "ramps": ["fire", "smoke", "dust"], "crowds": [
		{"n": 9, "fan": [0, 360], "far": [0.15, 0.46], "r": [0.22, 0.34], "rise": 0.6, "hot": -0.9, "cool": 0.0, "deep": 0.3}]},
	"trail": {"size": 12, "also": [18], "at": 1.3, "steps": [2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 6, 6], "thin": 0.3, "bare": true, "ramps": ["fire", "soot", "dust"], "crowds": [
		{"n": 11, "fan": [0, 360], "far": [0.12, 0.5], "r": [0.2, 0.34], "rise": 0.7, "hot": 1.0, "cool": 3.4, "deep": 0.3}]},
	"burn": {"size": 24, "at": 1.86, "floor": 1.9, "steps": [4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4], "loop": true, "flows": true, "foot": 0.06, "sway": 0.2, "ramps": ["fire", "soot", "dust"], "crowds": [
		{"n": 18, "fan": [-178, -2], "far": [0.05, 0.56], "tall": 0.08, "r": [0.1, 0.17], "small": 0.95, "rise": 0.75, "wide": -0.5, "hot": 1.0, "cool": 0.85, "gone": 0.85, "deep": 0.3},
		{"n": 15, "fan": [-178, -2], "far": [0.02, 0.46], "tall": 0.08, "r": [0.09, 0.15], "small": 0.95, "rise": 1.9, "wide": -0.55, "hot": 1.08, "cool": 0.72, "gone": 1.0, "deep": 0.35, "tail": 9, "step": 0.022, "root": 1.7, "tongue": true}]},
	"plume": {"size": 64, "at": 1.92, "steps": [5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5], "loop": true, "column": 0.6, "sway": 0.09, "ramps": ["fire", "soot", "dust"], "crowds": [
		{"n": 44, "fan": [-170, -10], "far": [0.02, 0.09], "wide": 3.6, "tall": 0.2, "r": [0.1, 0.19], "small": 0.35, "grow": 0.9, "rise": 2.1, "hot": 0.35, "cool": 3.2, "gone": 1.0, "fade": true, "deep": 0.15},
		{"n": 34, "fan": [-170, -10], "far": [0.05, 0.13], "wide": 4.0, "tall": 0.2, "r": [0.04, 0.09], "small": 0.5, "grow": 0.9, "rise": 2.1, "hot": 0.0, "cool": 2.0, "gone": 1.0, "fade": true, "deep": 0.2, "z": 0.08}]}}

static func ramps_of(kind: String) -> Array:
	return ALL[kind].ramps.map(func(name: String) -> Array: return RAMPS[name])
