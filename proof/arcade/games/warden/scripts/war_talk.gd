class_name WarTalk
extends RefCounted
## A talk: lines one after the other, letters that appear, a choice at the very end. Which talk comes next depends on what was done.

const LETTERS: float = 0.75          ## per step
const CHOICES: Array[String] = ["choice_stay", "choice_go"]

var key: String = ""
var lines: Array = []
var at: int = 0
var letters: float = 0.0
var with := Vector3.ZERO
var choice: int = -1                 ## -1 = no choice open


func begin(a_key: String, a_with: Vector3) -> void:
	key = a_key
	lines = WarText.lines(a_key)
	at = 0
	letters = 0.0
	with = a_with
	choice = -1


func line() -> String:
	return lines[at][1] if at < lines.size() else ""


func who() -> String:
	return WarText.who(lines[at][0]) if at < lines.size() else ""


func whole() -> bool:
	return letters >= line().length()


func step(g: WarGame) -> void:
	letters += LETTERS
	if int(letters) % 4 == 0 and not whole() and int(letters) != int(letters - LETTERS):
		SndBox.play("war_talk", null, 0.12)
	if g.t < 6 or not Input.is_action_just_pressed("war_ok"):
		return
	if not whole():
		letters = 9999.0
		return
	SndBox.play("select", null, 0.0)
	at += 1
	letters = 0.0
	if at >= lines.size():
		g.talk_done(key)


## What a person has to say now.
static func next_line(who_id: String, s: WarSave) -> String:
	if who_id == "maud":
		if "hall" in s.lit or "crown" in s.lit:
			return "talk_maud_4" if "crown" in s.lit else "talk_maud_3"
		if "tide" in s.opened:
			return "talk_maud_3"
		return "talk_maud_2" if "sail" in s.embers else "talk_maud_1"
	if "draught" in s.embers:
		return "talk_pell_3" if "talk_pell_2" in s.told else "talk_pell_2"
	return "talk_pell_1"
