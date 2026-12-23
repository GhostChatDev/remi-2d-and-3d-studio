class_name SndGuns
extends RefCounted
## The building stones of shots and explosions, made and played like those of SndParts. They lie in a file of their own, guns.res, which is
## read when the first of them sounds: a game without weapons that bang never carries it in memory.
##   SndLayers.play("shot", {"kind": "rifle"}, at)      SndBox.play("blast_fuel", at)      the lines are in SndLayers.TABLE

const FILE: String = "res://kit/sound/guns.res"

const ALL: Dictionary = {
	# --- shots: the bang, what the weapon does with its iron, and the shell that falls. Then explosions, each of another stuff
	"bang_1": {"len": 0.16, "loud": 0.15, "squash": 1.8, "kin": 4, "voices": [
		{"wave": "noise", "f0": 24000.0, "len": 0.15, "attack": 0.0003, "decay": 42.0, "lp": 9000.0, "lp1": 1100.0, "bend": 45.0, "hp": 260.0},
		{"wave": "pulse", "f0": 620.0, "f1": 170.0, "bend": 70.0, "duty": 0.35, "len": 0.09, "attack": 0.0004, "decay": 38.0, "vol": 0.7, "lp": 2600.0}]},
	"bang_2": {"len": 0.26, "loud": 0.2, "squash": 2.4, "kin": 4, "voices": [
		{"wave": "noise", "f0": 24000.0, "len": 0.25, "attack": 0.0003, "decay": 24.0, "lp": 10000.0, "lp1": 900.0, "bend": 30.0, "hp": 200.0, "vol": 1.2},
		{"wave": "pulse", "f0": 480.0, "f1": 125.0, "bend": 55.0, "duty": 0.3, "len": 0.14, "attack": 0.0004, "decay": 24.0, "vol": 0.8, "lp": 2200.0},
		{"wave": "sine", "f0": 210.0, "f1": 85.0, "bend": 30.0, "len": 0.16, "decay": 20.0, "vol": 0.7, "drive": 1.0}]},
	"bang_3": {"len": 0.55, "loud": 0.27, "squash": 2.8, "kin": 3, "voices": [
		{"wave": "noise", "f0": 22000.0, "len": 0.5, "attack": 0.0004, "decay": 11.0, "lp": 7000.0, "lp1": 800.0, "bend": 16.0, "hp": 260.0, "vol": 2.0},
		{"wave": "noise", "f0": 15000.0, "at": 0.018, "len": 0.2, "attack": 0.001, "decay": 24.0, "vol": 0.9, "lp": 3500.0, "hp": 300.0},
		{"wave": "sine", "f0": 250.0, "f1": 74.0, "bend": 20.0, "len": 0.45, "attack": 0.0008, "decay": 11.0, "vol": 0.6, "drive": 2.2}]},
	"iron": {"len": 0.17, "loud": 0.045, "kin": 4, "voices": [
		{"wave": "modes", "modes": SndParts.METAL, "f0": 1450.0, "at": 0.035, "len": 0.05, "attack": 0.0005, "decay": 95.0},
		{"wave": "modes", "modes": SndParts.METAL, "f0": 1900.0, "at": 0.085, "len": 0.07, "attack": 0.0005, "decay": 85.0, "vol": 1.2},
		{"wave": "noise", "f0": 14000.0, "at": 0.03, "len": 0.07, "attack": 0.004, "decay": 40.0, "vol": 0.6, "hp": 1500.0}]},
	"pump": {"len": 0.42, "loud": 0.075, "kin": 3, "voices": [
		{"wave": "noise", "f0": 9000.0, "at": 0.0, "len": 0.12, "attack": 0.03, "decay": 16.0, "lp": 3000.0, "hp": 500.0},
		{"wave": "modes", "modes": SndParts.METAL, "f0": 760.0, "at": 0.09, "len": 0.08, "attack": 0.0006, "decay": 60.0, "vol": 1.2},
		{"wave": "noise", "f0": 9000.0, "at": 0.21, "len": 0.1, "attack": 0.03, "decay": 18.0, "lp": 3600.0, "hp": 600.0},
		{"wave": "modes", "modes": SndParts.METAL, "f0": 1020.0, "at": 0.29, "len": 0.11, "attack": 0.0006, "decay": 48.0, "vol": 1.5}]},
	"zap_1": {"len": 0.2, "loud": 0.15, "squash": 0.8, "kin": 4, "voices": [
		{"wave": "saw", "f0": 2300.0, "f1": 240.0, "bend": 26.0, "len": 0.18, "attack": 0.0006, "decay": 17.0, "vol": 0.8, "lp": 5200.0},
		{"wave": "tri", "f0": 1150.0, "f1": 160.0, "bend": 22.0, "len": 0.19, "attack": 0.0006, "decay": 14.0, "vol": 1.0},
		{"wave": "noise", "f0": 20000.0, "len": 0.05, "attack": 0.0003, "decay": 80.0, "vol": 0.7, "hp": 900.0}]},
	"zap_2": {"len": 0.75, "loud": 0.24, "squash": 1.6, "kin": 3, "voices": [
		{"wave": "saw", "f0": 1500.0, "f1": 130.0, "bend": 10.0, "len": 0.7, "attack": 0.0008, "decay": 6.0, "vol": 0.8, "lp": 4800.0, "lp1": 900.0, "vib": 0.7, "vib_hz": 23.0},
		{"wave": "saw", "f0": 1530.0, "f1": 131.5, "bend": 9.6, "len": 0.7, "attack": 0.0008, "decay": 6.0, "vol": 0.7, "lp": 4200.0, "lp1": 800.0},
		{"wave": "sine", "f0": 330.0, "f1": 72.0, "bend": 11.0, "len": 0.6, "decay": 6.0, "vol": 1.1, "drive": 1.8},
		{"wave": "noise", "f0": 21000.0, "len": 0.4, "attack": 0.0004, "decay": 11.0, "vol": 0.8, "lp": 7000.0, "lp1": 900.0, "bend": 12.0, "hp": 250.0}]},
	"gather": {"len": 0.9, "loud": 0.09, "kin": 2, "voices": [
		{"wave": "tri", "f0": 180.0, "f1": 1150.0, "bend": 2.0, "len": 0.88, "attack": 0.12, "decay": 0.0, "release": 0.06, "vib": 0.35, "vib_hz": 13.0},
		{"wave": "saw", "f0": 91.0, "f1": 580.0, "bend": 2.0, "len": 0.88, "attack": 0.2, "release": 0.06, "vol": 0.35, "lp": 900.0, "lp1": 4200.0},
		{"wave": "noise", "f0": 9000.0, "f1": 22000.0, "bend": 2.0, "len": 0.88, "attack": 0.7, "release": 0.05, "vol": 0.25, "hp": 1800.0}]},
	"shell_hard": {"len": 0.62, "loud": 0.035, "kin": 4, "voices": [
		{"wave": "modes", "modes": SndParts.GLASS, "f0": 2950.0, "at": 0.0, "len": 0.16, "attack": 0.0004, "decay": 34.0},
		{"wave": "modes", "modes": SndParts.GLASS, "f0": 3250.0, "at": 0.17, "len": 0.13, "attack": 0.0004, "decay": 40.0, "vol": 0.7},
		{"wave": "modes", "modes": SndParts.GLASS, "f0": 3080.0, "at": 0.29, "len": 0.1, "attack": 0.0004, "decay": 46.0, "vol": 0.5},
		{"wave": "modes", "modes": SndParts.GLASS, "f0": 3400.0, "at": 0.37, "len": 0.2, "attack": 0.0004, "decay": 30.0, "vol": 0.35}]},
	"shell_soft": {"len": 0.16, "loud": 0.02, "kin": 4, "voices": [
		{"wave": "modes", "modes": SndParts.WOOD, "f0": 1300.0, "at": 0.0, "len": 0.04, "attack": 0.001, "decay": 110.0},
		{"wave": "noise", "f0": 7000.0, "at": 0.0, "len": 0.09, "attack": 0.003, "decay": 50.0, "vol": 0.5, "lp": 2600.0}]},
	"burst_1": {"len": 0.34, "loud": 0.2, "squash": 2.0, "kin": 4, "voices": [
		{"wave": "noise", "f0": 21000.0, "len": 0.32, "attack": 0.0004, "decay": 16.0, "lp": 7000.0, "lp1": 700.0, "bend": 22.0, "hp": 180.0, "vol": 1.2},
		{"wave": "sine", "f0": 300.0, "f1": 92.0, "bend": 26.0, "len": 0.28, "decay": 13.0, "vol": 0.9, "drive": 1.6}]},
	"burst_2": {"len": 1.15, "loud": 0.3, "squash": 2.6, "kin": 3, "voices": [
		{"wave": "noise", "f0": 20000.0, "len": 0.06, "attack": 0.0003, "decay": 45.0, "hp": 700.0, "vol": 1.2},
		{"wave": "noise", "f0": 15000.0, "len": 1.1, "attack": 0.002, "decay": 4.6, "lp": 5200.0, "lp1": 420.0, "bend": 6.5, "hp": 110.0, "vol": 1.6},
		{"wave": "noise", "f0": 21000.0, "at": 0.004, "len": 0.9, "attack": 0.001, "decay": 5.5, "vol": 3.0, "lp": 1500.0, "lp1": 650.0, "bend": 5.0, "hp": 300.0},
		{"wave": "sine", "f0": 230.0, "f1": 62.0, "bend": 12.0, "len": 0.9, "attack": 0.001, "decay": 5.5, "vol": 0.55, "drive": 3.0}]},
	"deep": {"len": 1.0, "loud": 0.17, "squash": 1.2, "kin": 2, "voices": [
		{"wave": "sine", "f0": 140.0, "f1": 41.0, "bend": 8.0, "len": 0.98, "attack": 0.001, "decay": 4.4, "release": 0.3, "vol": 0.9, "drive": 1.2},
		{"wave": "saw", "f0": 280.0, "f1": 82.0, "bend": 8.0, "len": 0.7, "attack": 0.001, "decay": 6.0, "vol": 0.7, "lp": 900.0, "hp": 160.0}]},
	"fire": {"len": 1.7, "loud": 0.15, "squash": 0.8, "kin": 2, "voices": [
		{"wave": "noise", "f0": 9000.0, "len": 1.65, "attack": 0.12, "decay": 1.7, "release": 0.5, "lp": 900.0, "lp1": 420.0, "bend": 1.5, "hp": 90.0},
		{"wave": "noise", "f0": 7000.0, "high": 14000.0, "grains": 13, "at": 0.05, "to": 1.2, "len": 0.3, "attack": 0.09, "decay": 7.0, "vol": 0.5, "lp": 1700.0, "hp": 250.0},
		{"wave": "noise", "f0": 20000.0, "grains": 34, "at": 0.15, "to": 1.6, "len": 0.012, "attack": 0.0005, "decay": 260.0, "vol": 0.8, "hp": 1400.0}]},
	"shrapnel": {"len": 1.25, "loud": 0.12, "squash": 0.4, "kin": 3, "voices": [
		{"wave": "modes", "modes": SndParts.METAL, "f0": 310.0, "len": 0.9, "attack": 0.001, "decay": 5.5, "vol": 0.8},
		{"wave": "modes", "modes": SndParts.METAL, "f0": 700.0, "high": 2600.0, "grains": 15, "at": 0.03, "to": 1.1, "len": 0.16, "attack": 0.0006, "decay": 26.0, "vol": 0.45},
		{"wave": "noise", "f0": 16000.0, "f1": 7000.0, "bend": 4.0, "at": 0.02, "len": 0.5, "attack": 0.03, "decay": 9.0, "vol": 0.25, "hp": 1800.0}]},
	"fountain": {"len": 1.6, "loud": 0.17, "squash": 0.6, "kin": 2, "voices": [
		{"wave": "noise", "f0": 15000.0, "len": 1.1, "attack": 0.06, "decay": 4.2, "lp": 1200.0, "lp1": 4200.0, "bend": 6.0, "hp": 260.0},
		{"wave": "noise", "f0": 18000.0, "at": 0.45, "len": 1.1, "attack": 0.25, "decay": 3.0, "vol": 0.55, "lp": 5200.0, "hp": 700.0},
		{"wave": "sine", "f0": 420.0, "high": 1700.0, "rise": 1.7, "grains": 30, "at": 0.35, "to": 1.55, "len": 0.035, "attack": 0.002, "decay": 55.0, "vol": 0.35}]},
	"echo": {"len": 1.5, "loud": 0.1, "kin": 2, "voices": [
		{"wave": "noise", "f0": 9000.0, "at": 0.16, "len": 0.5, "attack": 0.012, "decay": 9.0, "lp": 1900.0, "hp": 220.0},
		{"wave": "noise", "f0": 7000.0, "at": 0.41, "len": 0.6, "attack": 0.03, "decay": 7.0, "vol": 0.6, "lp": 1200.0, "hp": 180.0},
		{"wave": "noise", "f0": 6000.0, "at": 0.78, "len": 0.7, "attack": 0.06, "decay": 5.0, "vol": 0.35, "lp": 800.0, "hp": 150.0}]},
}
