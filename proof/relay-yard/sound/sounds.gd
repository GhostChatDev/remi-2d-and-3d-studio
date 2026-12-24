class_name Sounds
extends Node3D
## Plays the sounds. Things with a place use AudioStreamPlayer3D, so you hear where they are.
## Volumes in dB (0 = as recorded). Buses: Music and SFX, both under Master.

const DB: Dictionary = {"step": -17.0, "jump": -14.0, "land": -12.0, "key": -8.0, "hit": -7.0, "blip": -20.0, "lamp": -8.0,
	"sweeper": -8.0, "sea": -22.0, "music": -18.0}
const LOOPS: Array = ["sweeper", "sea", "music"]
const STEP_LENGTH: float = 1.3     # m, half of one walk cycle
const BLIP_EVERY: int = 3          # letters

var yard: Yard
var players: Dictionary = {}
var played: Dictionary = {}       # how often each sound was asked for
var walked: float = 0.0
var on_floor: bool = true
var letters: int = 0


func _init(p_yard: Yard) -> void:
	yard = p_yard


func _ready() -> void:
	name = "Sounds"
	for bus: String in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for id: String in DB:
		var stream: AudioStreamWAV = load("res://sound/%s.wav" % id)
		if LOOPS.has(id):
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_end = int(stream.get_length() * stream.mix_rate)
		var p: Node
		if id == "sweeper":
			var p3 := AudioStreamPlayer3D.new()
			p3.unit_size = 1.5         # m where it is at full volume
			p3.max_distance = 9.0      # m where it is silent
			yard.game.hazard_node.add_child(p3)
			p = p3
		else:
			p = AudioStreamPlayer.new()
			add_child(p)
		p.stream = stream
		p.volume_db = DB[id]
		p.bus = "Music" if id == "music" else "SFX"
		players[id] = p
		if LOOPS.has(id):
			play(id)
	yard.game.key_taken.connect(func() -> void:
		play("key")
		yard.art.burst(RunGame.PICKUP_POS + Vector3(0, 0.6, 0)))
	yard.game.lost.connect(func() -> void: play("hit"))
	yard.game.won.connect(func() -> void: play("lamp"))


## Every sound goes through here. Without a screen (tests) nothing is really played, only counted:
## a sound still playing when a headless run ends is reported as a leak.
func play(id: String, pitch: float = 1.0) -> void:
	played[id] = played.get(id, 0) + 1
	if DisplayServer.get_name() != "headless":
		players[id].pitch_scale = pitch
		players[id].play()


func _physics_process(delta: float) -> void:
	var p := yard.player
	if p.is_on_floor():
		walked += p.flat_speed() * delta
		if not on_floor:
			play("land")
	elif on_floor and p.velocity.y > 1.0:
		play("jump")
	on_floor = p.is_on_floor()
	if walked > STEP_LENGTH:
		walked = 0.0
		play("step", randf_range(0.85, 1.15))   # never twice the same (05)
	var box := yard.story.box
	var now := int(box.shown * box.text_label.text.length()) / BLIP_EVERY if box.visible and box.shown < 1.0 else 0
	if now != letters and now > 0 and box.name_label.visible:
		play("blip", randf_range(0.92, 1.05))
	letters = now
