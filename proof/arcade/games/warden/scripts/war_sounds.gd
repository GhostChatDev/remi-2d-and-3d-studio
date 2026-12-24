class_name WarSounds
extends RefCounted
## Sounds and tunes of the island, made by the sound kit from lists of numbers. tools/make_war_sounds.gd writes them to disk once;
## the game only loads them.

const FOLDER: String = "res://games/warden/sound/"
const TUNES: Array[String] = ["war_shore", "war_cave", "war_crown", "war_boss"]

const ALL: Dictionary = {
	"war_thunder": {"len": 2.8, "loud": 0.20, "squash": 1.0, "voices": [
		{"wave": "noise", "f0": 5000.0, "f1": 260.0, "bend": 3.0, "len": 2.7, "attack": 0.02, "decay": 1.7, "vol": 1.4, "lp": 900.0, "lp1": 160.0},
		{"wave": "sine", "f0": 62.0, "f1": 34.0, "bend": 2.0, "len": 2.2, "attack": 0.03, "decay": 1.8, "vol": 1.0},
		{"wave": "noise", "f0": 2400.0, "f1": 300.0, "at": 0.55, "len": 2.0, "attack": 0.15, "decay": 2.2, "vol": 0.9, "lp": 500.0, "lp1": 140.0}]},
	"war_parry": {"len": 0.8, "loud": 0.30, "squash": 0.8, "voices": [
		{"wave": "sine", "f0": 2210.0, "f1": 2190.0, "len": 0.75, "decay": 6.0, "vol": 0.7}, {"wave": "sine", "f0": 3330.0, "f1": 3310.0, "len": 0.6, "decay": 8.0, "vol": 0.5}, {"wave": "sine", "f0": 5120.0, "len": 0.4, "decay": 12.0, "vol": 0.3},
		{"wave": "noise", "f0": 19000.0, "f1": 7000.0, "bend": 40.0, "len": 0.05, "attack": 0.0006, "decay": 60.0, "vol": 1.3, "hp": 1500.0},
		{"wave": "sine", "f0": 240.0, "f1": 90.0, "bend": 26.0, "len": 0.16, "decay": 18.0, "vol": 1.0}]},
	"war_ready": {"len": 0.10, "loud": 0.09, "voices": [{"wave": "noise", "f0": 15000.0, "f1": 9000.0, "len": 0.09, "attack": 0.02, "decay": 28.0, "vol": 0.8, "hp": 3000.0}]},
	"war_heavy": {"len": 0.42, "loud": 0.17, "squash": 0.5, "voices": [
		{"wave": "noise", "f0": 9000.0, "f1": 3000.0, "len": 0.40, "attack": 0.20, "decay": 7.0, "lp": 500.0, "lp1": 2600.0, "bend": 7.0, "hp": 160.0, "vol": 1.6}]},
	"war_warn": {"len": 0.30, "loud": 0.13, "voices": [{"wave": "sine", "f0": 1560.0, "f1": 1860.0, "bend": 10.0, "len": 0.28, "attack": 0.004, "decay": 11.0, "vol": 0.6}, {"wave": "sine", "f0": 3130.0, "f1": 3720.0, "bend": 10.0, "len": 0.2, "decay": 16.0, "vol": 0.3}]},
	"war_break": {"len": 0.7, "loud": 0.32, "squash": 1.6, "voices": [
		{"wave": "sine", "f0": 190.0, "f1": 46.0, "bend": 16.0, "len": 0.5, "decay": 8.0, "vol": 1.6}, {"wave": "pulse", "f0": 1240.0, "f1": 700.0, "duty": 0.3, "len": 0.24, "decay": 15.0, "vol": 0.5, "hp": 500.0},
		{"wave": "noise", "f0": 14000.0, "f1": 2000.0, "bend": 10.0, "len": 0.6, "decay": 9.0, "vol": 1.0, "hp": 300.0}]},
	"war_crack": {"len": 0.34, "loud": 0.20, "squash": 1.0, "voices": [
		{"wave": "noise", "f0": 8000.0, "f1": 1800.0, "bend": 18.0, "len": 0.10, "attack": 0.0008, "decay": 34.0, "vol": 1.2}, {"wave": "noise", "f0": 5200.0, "f1": 1500.0, "at": 0.07, "len": 0.09, "decay": 40.0, "vol": 0.8},
		{"wave": "noise", "f0": 6200.0, "f1": 2500.0, "at": 0.14, "len": 0.18, "decay": 26.0, "vol": 0.6}, {"wave": "tri", "f0": 210.0, "f1": 110.0, "len": 0.12, "decay": 24.0, "vol": 0.8}]},
	"war_tired": {"len": 0.34, "loud": 0.10, "voices": [{"wave": "noise", "f0": 5000.0, "f1": 2500.0, "len": 0.32, "attack": 0.12, "decay": 9.0, "lp": 1800.0, "hp": 500.0, "vol": 1.0}]},
	"war_dodge": {"len": 0.36, "loud": 0.13, "voices": [{"wave": "tri", "f0": 880.0, "f1": 1320.0, "bend": 14.0, "len": 0.34, "decay": 10.0, "vol": 0.7}, {"wave": "noise", "f0": 16000.0, "len": 0.12, "attack": 0.03, "decay": 24.0, "vol": 0.4, "hp": 3000.0}]},
	"war_sail": {"len": 0.34, "loud": 0.17, "squash": 0.6, "voices": [{"wave": "noise", "f0": 6000.0, "f1": 1600.0, "bend": 14.0, "len": 0.30, "attack": 0.01, "decay": 14.0, "lp": 2600.0, "vol": 1.2}, {"wave": "sine", "f0": 150.0, "f1": 80.0, "bend": 20.0, "len": 0.14, "decay": 20.0, "vol": 0.8}]},
	"war_drink": {"len": 0.5, "loud": 0.12, "voices": [{"wave": "sine", "f0": 300.0, "f1": 520.0, "bend": 20.0, "len": 0.10, "decay": 20.0, "vol": 0.8}, {"wave": "sine", "f0": 340.0, "f1": 580.0, "bend": 20.0, "at": 0.17, "len": 0.10, "decay": 20.0, "vol": 0.8}, {"wave": "sine", "f0": 380.0, "f1": 660.0, "bend": 20.0, "at": 0.34, "len": 0.12, "decay": 18.0, "vol": 0.8}]},
	"war_roar": {"len": 1.5, "loud": 0.32, "squash": 2.0, "voices": [
		{"wave": "saw", "f0": 96.0, "f1": 58.0, "bend": 2.0, "len": 1.4, "attack": 0.10, "decay": 2.0, "vol": 1.0, "lp": 900.0, "vib": 0.8, "vib_hz": 11.0}, {"wave": "noise", "f0": 2600.0, "f1": 700.0, "len": 1.4, "attack": 0.12, "decay": 2.2, "vol": 1.0, "lp": 1500.0, "lp1": 400.0},
		{"wave": "sine", "f0": 120.0, "f1": 36.0, "bend": 5.0, "at": 0.10, "len": 1.2, "decay": 3.0, "vol": 1.4}]},
	"war_vanish": {"len": 0.6, "loud": 0.17, "voices": [{"wave": "sine", "f0": 1200.0, "f1": 180.0, "bend": 7.0, "len": 0.55, "decay": 6.0, "vol": 0.6}, {"wave": "noise", "f0": 14000.0, "f1": 2000.0, "bend": 6.0, "len": 0.5, "decay": 7.0, "vol": 0.6, "hp": 700.0}]},
	"war_bolt": {"len": 0.5, "loud": 0.16, "voices": [{"wave": "tri", "f0": 420.0, "f1": 900.0, "bend": 6.0, "len": 0.45, "attack": 0.02, "decay": 7.0, "vol": 0.8, "vib": 0.6, "vib_hz": 18.0}, {"wave": "noise", "f0": 5000.0, "f1": 9000.0, "len": 0.3, "attack": 0.05, "decay": 10.0, "vol": 0.4, "hp": 900.0}]},
	"war_wave": {"len": 0.8, "loud": 0.24, "squash": 1.4, "voices": [{"wave": "noise", "f0": 6000.0, "f1": 900.0, "bend": 4.0, "len": 0.75, "attack": 0.02, "decay": 5.0, "vol": 1.2, "lp": 2600.0, "lp1": 500.0}, {"wave": "saw", "f0": 140.0, "f1": 60.0, "bend": 6.0, "len": 0.5, "decay": 7.0, "vol": 0.6, "lp": 800.0}]},
	"war_mark": {"len": 0.7, "loud": 0.12, "voices": [{"wave": "sine", "f0": 620.0, "f1": 1900.0, "bend": 2.0, "len": 0.68, "attack": 0.1, "decay": 1.0, "vol": 0.6}, {"wave": "noise", "f0": 9000.0, "f1": 18000.0, "len": 0.66, "attack": 0.4, "decay": 1.0, "vol": 0.3, "hp": 2500.0}]},
	"war_strike": {"len": 0.9, "loud": 0.34, "squash": 2.2, "voices": [{"wave": "noise", "f0": 21000.0, "f1": 3000.0, "bend": 9.0, "len": 0.5, "attack": 0.0006, "decay": 11.0, "vol": 1.6}, {"wave": "sine", "f0": 210.0, "f1": 38.0, "bend": 14.0, "len": 0.7, "decay": 5.0, "vol": 1.5}, {"wave": "noise", "f0": 1800.0, "f1": 400.0, "at": 0.08, "len": 0.8, "decay": 5.0, "vol": 0.8, "lp": 1200.0}]},
	"war_splash": {"len": 0.7, "loud": 0.24, "squash": 0.8, "voices": [{"wave": "noise", "f0": 9000.0, "f1": 1200.0, "bend": 8.0, "len": 0.65, "attack": 0.004, "decay": 7.0, "vol": 1.2, "lp": 4200.0, "lp1": 700.0}, {"wave": "sine", "f0": 170.0, "f1": 70.0, "bend": 18.0, "len": 0.2, "decay": 14.0, "vol": 1.0}]},
	"war_fire": {"len": 1.4, "loud": 0.24, "squash": 0.8, "voices": [{"wave": "noise", "f0": 1200.0, "f1": 6000.0, "bend": 4.0, "len": 1.3, "attack": 0.18, "decay": 2.6, "vol": 1.2, "lp": 700.0, "lp1": 3000.0}, {"wave": "tri", "f0": 196.0, "len": 1.2, "attack": 0.05, "decay": 2.5, "vol": 0.6}, {"wave": "tri", "f0": 293.7, "at": 0.12, "len": 1.2, "attack": 0.05, "decay": 2.5, "vol": 0.6}, {"wave": "tri", "f0": 392.0, "at": 0.24, "len": 1.1, "attack": 0.05, "decay": 2.5, "vol": 0.6}]},
	"war_drag": {"len": 0.34, "loud": 0.12, "squash": 0.8, "voices": [{"wave": "noise", "f0": 1500.0, "f1": 1100.0, "len": 0.33, "attack": 0.06, "decay": 5.0, "vol": 1.0, "lp": 900.0}, {"wave": "saw", "f0": 52.0, "f1": 47.0, "len": 0.33, "attack": 0.05, "decay": 5.0, "vol": 0.5, "lp": 500.0}]},
	"war_talk": {"len": 0.045, "loud": 0.06, "voices": [{"wave": "tri", "f0": 330.0, "f1": 300.0, "len": 0.04, "decay": 40.0, "vol": 0.8}]},
}

static var _done: bool = false


static func install() -> void:
	if _done:
		return
	_done = true
	var levels: Dictionary = {}
	if FileAccess.file_exists(FOLDER + "levels.json"):
		levels = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "levels.json"))
	for id: String in ALL.keys() + TUNES:
		var path: String = FOLDER + id + ".wav"
		var s: AudioStream = load(path) if ResourceLoader.exists(path) else null
		if s != null and id in TUNES:
			SndChip.loop_whole(s)
		SndBox.add(id, s, levels.get(id, 0.0))
