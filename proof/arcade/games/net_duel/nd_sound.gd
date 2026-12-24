class_name NdSound
extends RefCounted
## Which sound goes with which event of a match. The list has every event once, so nothing sounds twice after going back.

const HITS: Array[String] = ["hit_light", "hit_light", "hit_mid", "hit_heavy", "hit_heavy"]
const OTHERS: Dictionary = {"block": "block", "whiff": "whoosh", "throw": "throw", "tech": "block", "clash": "block", "wall": "hit_heavy", "bound": "hit_mid", "land": "step",
	"shot": "shot", "super": "blast", "glow": "level_up", "glow_end": "door", "mark": "coin", "ko": "ko", "round": "warn", "time": "warn", "over": "select"}


static func play(events: Array[Dictionary], stage: NdStage) -> void:
	for e in events:
		var id: String = HITS[clampi(e.level, 0, 4)] if e.id == "hit" or e.id == "counter" else OTHERS.get(e.id, "")
		if id != "":
			SndBox.play(id, Vector3(e.x, e.y, e.z) * NdStage.MM if stage != null else null)
		if e.id == "ko" or e.id == "super":
			SndBox.duck(-10.0, 0.9)
