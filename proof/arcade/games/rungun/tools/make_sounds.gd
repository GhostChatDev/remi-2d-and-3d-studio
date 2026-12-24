extends SceneTree
## Makes the sounds of this game and the parade in four stages (the more musicians are free, the more play) into sound/.
##   godot --headless -s games/rungun/tools/make_sounds.gd        then godot --headless --import

const TO: String = "res://games/rungun/sound/"
const BOOM: Dictionary = {"wave": "sine", "f0": 150.0, "f1": 30.0, "bend": 9.0, "len": 0.7, "decay": 5.0, "vol": 1.5}
const CRACK: Dictionary = {"wave": "noise", "f0": 16000.0, "f1": 2200.0, "bend": 26.0, "len": 0.12, "decay": 34.0, "vol": 1.0}
const ALL: Dictionary = {
	"run_pea": {"len": 0.12, "loud": 0.15, "squash": 1.0, "voices": [{"f0": 1250.0, "f1": 180.0, "bend": 40.0, "duty": 0.25, "len": 0.09, "decay": 28.0, "vol": 0.8}, {"wave": "noise", "f0": 14000.0, "f1": 4000.0, "len": 0.09, "decay": 45.0, "vol": 0.8}]},
	"run_heavy": {"len": 0.13, "loud": 0.17, "squash": 1.6, "voices": [{"wave": "sine", "f0": 260.0, "f1": 70.0, "bend": 40.0, "len": 0.1, "decay": 26.0, "vol": 1.2}, CRACK]},
	"run_scatter": {"len": 0.5, "loud": 0.3, "squash": 2.2, "voices": [BOOM, {"wave": "noise", "f0": 14000.0, "f1": 1500.0, "bend": 14.0, "len": 0.4, "decay": 10.0, "vol": 1.4}, {"wave": "noise", "f0": 2500.0, "at": 0.24, "len": 0.05, "decay": 60.0, "vol": 0.8}, {"wave": "noise", "f0": 3800.0, "at": 0.33, "len": 0.05, "decay": 60.0, "vol": 0.8}]},
	"run_flame": {"len": 0.24, "loud": 0.15, "voices": [{"wave": "noise", "f0": 5200.0, "f1": 1800.0, "bend": 8.0, "len": 0.23, "attack": 0.03, "decay": 9.0, "lp": 3400.0, "lp1": 900.0}]},
	"run_rocket": {"len": 0.5, "loud": 0.2, "squash": 1.0, "voices": [{"wave": "noise", "f0": 2500.0, "f1": 12000.0, "bend": 5.0, "len": 0.48, "attack": 0.01, "decay": 5.0, "vol": 1.0}, {"wave": "saw", "f0": 140.0, "f1": 420.0, "bend": 6.0, "len": 0.3, "decay": 8.0, "vol": 0.4}]},
	"run_laser": {"len": 0.14, "loud": 0.12, "voices": [{"wave": "saw", "f0": 1900.0, "f1": 900.0, "bend": 12.0, "len": 0.13, "decay": 9.0, "vol": 0.6, "vib": 2.0, "vib_hz": 40.0}, {"f0": 2850.0, "f1": 1400.0, "len": 0.12, "decay": 12.0, "vol": 0.4}]},
	"run_horn": {"len": 0.14, "loud": 0.18, "squash": 1.0, "voices": [{"wave": "saw", "f0": 294.0, "f1": 220.0, "bend": 12.0, "len": 0.13, "decay": 12.0, "vol": 0.9, "lp": 2400.0}, CRACK]},
	"run_cannon": {"len": 0.7, "loud": 0.3, "squash": 2.0, "voices": [BOOM, {"wave": "noise", "f0": 6000.0, "f1": 600.0, "bend": 12.0, "len": 0.5, "decay": 9.0, "vol": 1.0}]},
	"run_big_blast": {"len": 1.5, "loud": 0.4, "squash": 2.6, "voices": [{"wave": "sine", "f0": 120.0, "f1": 24.0, "bend": 5.0, "len": 1.3, "decay": 3.0, "vol": 2.0}, {"wave": "noise", "f0": 12000.0, "f1": 500.0, "bend": 5.0, "len": 1.4, "decay": 3.0, "vol": 1.3, "lp": 6000.0, "lp1": 300.0}, {"wave": "noise", "f0": 2600.0, "f1": 400.0, "at": 0.2, "len": 0.8, "decay": 5.0, "vol": 0.9}]},
	"run_pop": {"len": 0.3, "loud": 0.2, "squash": 1.4, "voices": [{"wave": "sine", "f0": 220.0, "f1": 50.0, "bend": 20.0, "len": 0.24, "decay": 12.0, "vol": 1.2}, {"wave": "noise", "f0": 9000.0, "f1": 1200.0, "bend": 16.0, "len": 0.25, "decay": 15.0, "vol": 0.9}]},
	"run_rifle": {"len": 0.26, "loud": 0.17, "squash": 1.0, "voices": [{"wave": "tri", "f0": 520.0, "f1": 120.0, "bend": 20.0, "len": 0.16, "decay": 16.0, "vol": 1.0}, {"wave": "noise", "f0": 7000.0, "f1": 1500.0, "len": 0.2, "decay": 22.0, "vol": 0.7}]},
	"run_tick": {"len": 0.06, "loud": 0.09, "voices": [{"wave": "noise", "f0": 9000.0, "len": 0.05, "decay": 70.0, "hp": 1500.0}]},
	"run_clank": {"len": 0.16, "loud": 0.13, "voices": [{"f0": 1480.0, "f1": 1400.0, "duty": 0.3, "len": 0.12, "decay": 34.0, "vol": 0.5}, {"f0": 2217.0, "duty": 0.5, "len": 0.14, "decay": 28.0, "vol": 0.35}, {"wave": "noise", "f0": 9000.0, "len": 0.03, "decay": 80.0}]},
	"run_shell": {"len": 0.12, "loud": 0.05, "voices": [{"wave": "sine", "f0": 4200.0, "len": 0.1, "decay": 34.0}, {"wave": "sine", "f0": 5400.0, "at": 0.03, "len": 0.08, "decay": 40.0, "vol": 0.6}]},
	"run_crash": {"len": 0.45, "loud": 0.2, "squash": 1.0, "voices": [{"wave": "noise", "f0": 9000.0, "f1": 1500.0, "len": 0.12, "decay": 30.0}, {"wave": "noise", "f0": 3000.0, "at": 0.07, "len": 0.1, "decay": 40.0}, {"wave": "noise", "f0": 2200.0, "at": 0.16, "len": 0.09, "decay": 40.0}, {"wave": "tri", "f0": 300.0, "f1": 90.0, "bend": 20.0, "len": 0.2, "decay": 15.0}]},
	"run_splash": {"len": 0.5, "loud": 0.13, "voices": [{"wave": "noise", "f0": 5000.0, "f1": 1500.0, "bend": 5.0, "len": 0.48, "attack": 0.03, "decay": 8.0, "lp": 4000.0, "lp1": 700.0}]},
	"run_jump": {"len": 0.13, "loud": 0.08, "voices": [{"wave": "tri", "f0": 260.0, "f1": 520.0, "bend": 14.0, "len": 0.12, "decay": 14.0}]},
	"run_step": {"len": 0.08, "loud": 0.08, "voices": [{"wave": "noise", "f0": 2600.0, "f1": 900.0, "bend": 40.0, "len": 0.07, "decay": 55.0, "lp": 2200.0}]},
	"run_stomp": {"len": 0.22, "loud": 0.16, "squash": 1.2, "voices": [{"wave": "sine", "f0": 140.0, "f1": 45.0, "bend": 24.0, "len": 0.2, "decay": 15.0, "vol": 1.4}, {"wave": "noise", "f0": 1800.0, "f1": 500.0, "len": 0.12, "decay": 26.0, "vol": 0.7}]},
	"run_big_stomp": {"len": 0.8, "loud": 0.34, "squash": 2.2, "voices": [{"wave": "sine", "f0": 110.0, "f1": 26.0, "bend": 10.0, "len": 0.75, "decay": 5.0, "vol": 2.0}, {"wave": "noise", "f0": 3500.0, "f1": 400.0, "len": 0.6, "decay": 8.0, "vol": 1.0}]},
	"run_throw": {"len": 0.18, "loud": 0.1, "voices": [{"wave": "noise", "f0": 6000.0, "f1": 14000.0, "len": 0.17, "attack": 0.05, "decay": 12.0, "lp": 1200.0, "lp1": 5000.0, "hp": 300.0}]},
	"run_knife": {"len": 0.15, "loud": 0.15, "voices": [{"wave": "noise", "f0": 20000.0, "f1": 9000.0, "len": 0.12, "attack": 0.01, "decay": 26.0, "hp": 2200.0}, {"wave": "sine", "f0": 3300.0, "len": 0.13, "decay": 28.0, "vol": 0.3}]},
	"run_snap": {"len": 0.35, "loud": 0.28, "squash": 1.6, "voices": [{"f0": 700.0, "f1": 180.0, "bend": 20.0, "duty": 0.3, "len": 0.2, "decay": 16.0, "vol": 0.8}, CRACK, {"wave": "sine", "f0": 150.0, "f1": 50.0, "len": 0.3, "decay": 12.0, "vol": 1.2}]},
	"run_servo": {"len": 0.5, "loud": 0.12, "voices": [{"wave": "saw", "f0": 180.0, "f1": 420.0, "bend": 4.0, "len": 0.48, "attack": 0.03, "decay": 2.0, "vol": 0.6, "lp": 1800.0, "vib": 0.6, "vib_hz": 22.0}]},
	"run_charge": {"len": 0.24, "loud": 0.12, "voices": [{"f0": 330.0, "f1": 1400.0, "bend": 6.0, "duty": 0.2, "len": 0.22, "attack": 0.02, "decay": 4.0, "vol": 0.6}]},
	"run_engine": {"len": 0.4, "loud": 0.1, "voices": [{"wave": "saw", "f0": 62.0, "len": 0.38, "attack": 0.04, "decay": 3.0, "lp": 700.0, "drive": 1.5, "vib": 1.0, "vib_hz": 14.0}]},
	"run_rotor": {"len": 0.9, "loud": 0.1, "voices": [{"wave": "noise", "f0": 1800.0, "len": 0.88, "attack": 0.1, "decay": 1.0, "lp": 900.0, "vib": 8.0, "vib_hz": 16.0}, {"wave": "saw", "f0": 90.0, "len": 0.85, "decay": 1.5, "vib": 4.0, "vib_hz": 16.0, "lp": 700.0, "vol": 0.6}]},
	"run_whee": {"len": 0.7, "loud": 0.09, "voices": [{"wave": "sine", "f0": 1700.0, "f1": 600.0, "bend": 2.4, "len": 0.68, "attack": 0.04, "decay": 1.2}]},
	"run_whistle": {"len": 0.5, "loud": 0.15, "voices": [{"wave": "sine", "f0": 2400.0, "len": 0.16, "attack": 0.01, "decay": 2.0, "vib": 1.2, "vib_hz": 30.0}, {"wave": "sine", "f0": 2400.0, "at": 0.2, "len": 0.28, "attack": 0.01, "decay": 3.0, "vib": 1.2, "vib_hz": 30.0}]},
	"run_yell": {"len": 0.32, "loud": 0.14, "voices": [{"f0": 420.0, "f1": 210.0, "bend": 5.0, "duty": 0.18, "duty1": 0.4, "len": 0.3, "attack": 0.01, "decay": 6.0, "vol": 0.8, "lp": 2400.0, "vib": 0.8, "vib_hz": 13.0}, {"wave": "saw", "f0": 840.0, "f1": 400.0, "bend": 5.0, "len": 0.2, "decay": 9.0, "vol": 0.3, "lp": 2000.0}]},
	"run_dead": {"len": 0.7, "loud": 0.22, "voices": [{"f0": 880.0, "f1": 150.0, "bend": 3.6, "duty": 0.3, "len": 0.6, "decay": 3.0, "vol": 0.8, "vib": 1.0, "vib_hz": 11.0}, {"wave": "noise", "f0": 6000.0, "f1": 900.0, "len": 0.3, "decay": 12.0, "vol": 0.6}]},
	"run_gun_up": {"len": 0.3, "loud": 0.18, "voices": [{"wave": "noise", "f0": 5000.0, "len": 0.05, "decay": 60.0}, {"wave": "noise", "f0": 3000.0, "at": 0.09, "len": 0.06, "decay": 50.0}, {"f0": 440.0, "at": 0.09, "len": 0.08, "decay": 14.0, "vol": 0.6}, {"f0": 660.0, "at": 0.16, "len": 0.13, "decay": 14.0, "vol": 0.6}]},
	"run_bell": {"len": 0.35, "loud": 0.13, "voices": [{"wave": "sine", "f0": 1318.0, "len": 0.16, "decay": 14.0}, {"wave": "sine", "f0": 1046.0, "at": 0.16, "len": 0.18, "decay": 14.0}]},
	"run_steam": {"len": 0.6, "loud": 0.1, "voices": [{"wave": "noise", "f0": 20000.0, "len": 0.58, "attack": 0.02, "decay": 4.0, "hp": 1800.0}]},
	"run_go": {"len": 0.35, "loud": 0.15, "voices": [{"f0": 784.0, "duty": 0.25, "len": 0.08, "decay": 8.0, "vol": 0.6}, {"f0": 1046.0, "duty": 0.25, "at": 0.12, "len": 0.08, "decay": 8.0, "vol": 0.6}, {"f0": 1046.0, "duty": 0.25, "at": 0.22, "len": 0.12, "decay": 10.0, "vol": 0.6}]},
	"run_count": {"len": 0.05, "loud": 0.09, "voices": [{"f0": 1320.0, "duty": 0.5, "len": 0.045, "decay": 40.0}]},
	"run_band_tuba": {"len": 0.95, "loud": 0.22, "voices": [{"wave": "tri", "f0": 87.3, "len": 0.2, "attack": 0.015, "decay": 5.0}, {"wave": "saw", "f0": 87.3, "len": 0.2, "attack": 0.015, "decay": 6.0, "vol": 0.4, "lp": 700.0}, {"wave": "tri", "f0": 130.8, "at": 0.26, "len": 0.16, "attack": 0.015, "decay": 6.0}, {"wave": "tri", "f0": 174.6, "at": 0.46, "len": 0.16, "attack": 0.015, "decay": 6.0}, {"wave": "tri", "f0": 87.3, "at": 0.68, "len": 0.26, "attack": 0.015, "decay": 5.0}]},
	"run_band_trumpet": {"len": 0.95, "loud": 0.18, "voices": [{"f0": 523.3, "duty": 0.12, "duty1": 0.35, "len": 0.1, "attack": 0.01, "decay": 3.0}, {"f0": 523.3, "duty": 0.12, "duty1": 0.35, "at": 0.13, "len": 0.1, "attack": 0.01, "decay": 3.0}, {"f0": 523.3, "duty": 0.12, "at": 0.26, "len": 0.1, "attack": 0.01, "decay": 3.0}, {"f0": 698.5, "duty": 0.12, "duty1": 0.4, "at": 0.4, "len": 0.5, "attack": 0.01, "decay": 2.4, "vib": 0.3, "vib_hz": 6.0, "vib_wait": 0.15}]},
	"run_band_drum": {"len": 0.95, "loud": 0.2, "voices": [{"wave": "noise", "f0": 9000.0, "len": 0.08, "decay": 36.0}, {"wave": "noise", "f0": 9000.0, "at": 0.11, "len": 0.08, "decay": 36.0}, {"wave": "noise", "f0": 9000.0, "at": 0.22, "len": 0.08, "decay": 36.0}, {"wave": "noise", "f0": 9000.0, "at": 0.33, "len": 0.08, "decay": 36.0}, {"wave": "sine", "f0": 160.0, "f1": 60.0, "at": 0.46, "len": 0.3, "decay": 10.0, "vol": 1.6}, {"wave": "noise", "f0": 20000.0, "at": 0.46, "len": 0.48, "decay": 6.0, "hp": 2500.0}]},
	"run_fanfare": {"len": 1.6, "loud": 0.22, "voices": [{"f0": 392.0, "duty": 0.12, "duty1": 0.3, "len": 0.14, "attack": 0.01, "decay": 3.0}, {"f0": 523.3, "duty": 0.12, "at": 0.18, "len": 0.14, "attack": 0.01, "decay": 3.0}, {"f0": 659.3, "duty": 0.12, "at": 0.36, "len": 0.14, "attack": 0.01, "decay": 3.0}, {"f0": 784.0, "duty": 0.12, "duty1": 0.4, "at": 0.56, "len": 1.0, "attack": 0.01, "decay": 1.6, "vib": 0.25, "vib_hz": 6.0, "vib_wait": 0.2}, {"f0": 523.3, "duty": 0.2, "at": 0.56, "len": 1.0, "decay": 1.6, "vol": 0.6}, {"wave": "tri", "f0": 130.8, "at": 0.56, "len": 1.0, "decay": 1.6}, {"wave": "noise", "f0": 20000.0, "at": 0.56, "len": 0.9, "decay": 4.0, "hp": 2500.0, "vol": 0.6}]}}

## The parade: each stage has the channels of those before.
const STAGES: Array = [["d", "n"], ["d", "n", "w"], ["d", "n", "w", "p2"], ["d", "n", "w", "p2", "p1"]]


func _initialize() -> void:
	var levels := {}
	for id: String in ALL:
		var spec: Dictionary = ALL[id]
		var s := SndChip.silence(spec.len, 22050)
		for v: Dictionary in spec.voices:
			SndChip.voice(s, 22050, v)
		s = SndChip.finish(s, 22050, spec.loud, spec.get("squash", 0.0))
		levels[id] = snappedf(minf(0.0, linear_to_db(spec.loud / SndChip.loudness(s, 22050))), 0.1)
		SndChip.save(SndChip.stream(s, 22050), TO + id + ".wav")
	var lines := FileAccess.get_file_as_string(TO + "parade.txt").split("\n")
	for i in STAGES.size():
		var kept: PackedStringArray = []
		for line in lines:
			var words := line.split(" ", false)
			if words.size() < 3 or words[0].length() != 1 or words[1] in STAGES[i]:
				kept.append(line)
		var song := SndSong.parse("\n".join(kept))
		if not song.problems.is_empty():
			printerr("parade: ", "\n  ".join(song.problems))
			continue
		SndChip.save(SndChip.stream(song.render(), SndSong.RATE, 8, true), TO + "run_parade_%d.wav" % (i + 1))
		print("parade %d: %.1f s" % [i + 1, song.seconds()])
	var f := FileAccess.open(TO + "levels.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(levels, "\t") + "\n")
	print("%d sounds" % ALL.size())
	quit()
