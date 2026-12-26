class_name MapPlay
extends Node
## Lets the beats of a room happen (MapBeats says when): signs, words, apples, music, the light of the hour. Its helpers: MapWaves the fights, MapWay doors and bars, MapWet the water,
## MapGuide hints and the arrow. MapGame makes one for each room and frees it.

const SLOW: float = 1.0 / 1500.0          # hours in a step, when the light is nearly at the hour of a beat
const CATCHES: float = 1.0 / 800.0        # and so much of the way that is left, when it lies far behind
const SIGNS: float = 0.38                 # a sign is a little lighter than what stands around it
const NIGHT_PAPER: Color = Color(0.82, 0.73, 0.60)
const AFTER_TALK: int = 30
const BREATH: int = 50                     # steps from the last blow of a fight to whatever comes next: it may be seen
const PROUD_FOR: int = 150                 # steps after a won crowd in which he looks for a quiet moment
const CALM_FOR: int = 16                   # steps he has to stand still for it
const QUIET: int = 210                    # steps without a word before the large words come: what somebody still wants to remark comes first

var game: MapGame
var stage: MapStage
var tale: TalGame
var beats: MapBeats
var waves: MapWaves
var way: MapWay
var wet: MapWet
var guide: MapGuide
var scraps: MapScraps
var straw: MapStraw = null
var duel: MapDuel = null
var sign: MapSign = null
var apples: MapApples = null
var hour: float = 0.0                     # where the light goes to
var safe: Vector2 = Vector2.INF
var _line: String = ""                   # large words that wait until nobody speaks
var _breath: int = 0
var _proud: int = 0                         # steps in which he may still show off after a won crowd
var _calm: int = 0
var _quiet: int = 0
var rank: MapRank
var _returns: int = 0                      # steps until he is taken back from a fight he fought again
var _hums: float = 0.0
var _night: float = -1.0


static func of(g: MapGame) -> MapPlay:
	var p := MapPlay.new()
	p.game = g
	p.stage = g.stage
	p.tale = g.tale
	p.beats = MapBeats.of(g.stage.room, g.tale)
	p.hour = p.stage.place.hour
	return p


func _exit_tree() -> void:
	MapSounds.goes_on("hum", 0.0)


func _ready() -> void:
	waves = MapWaves.of(self)
	waves.over.connect(_beaten)
	if tale.now.has("again") and tale.now.flags.has(tale.now.again.get("flag", "")):
		_returns = 60                                    # it was won and the game closed before he was taken back
	way = MapWay.of(game)
	rank = MapRank.of(self)
	wet = MapWet.of(self)
	guide = MapGuide.of(game)
	scraps = MapScraps.of(game)
	if stage.place.strings != null:
		stage.place.strings.struck.connect(_swung)
	var spots: Dictionary = stage.place.level.spots
	if spots.has("apples"):
		var at: Array = spots.apples[0]
		apples = MapApples.hang(game, Vector2(at[0], at[1]))
		apples.rained.connect(func(_n: int) -> void: beats.tell("apples"))
	duel = MapDuel.of(self)
	if duel != null:
		duel.over.connect(_won)
	if stage.row.has("straw"):
		straw = MapStraw.stands(game, float(stage.row.straw))
		straw.struck.connect(func(_n: int) -> void: beats.tell("straw"))


var fights: bool:
	get:
		return waves != null and waves.fights or duel != null and duel.fights
var lock: Vector2:
	get:
		return waves.lock


## Something here must be over before he may leave.
func is_fighting() -> bool:
	return waves.fights or duel != null and duel.fights or waves.is_coming() and beats.now().get("do", "") == "wave"


func _physics_process(_delta: float) -> void:
	if ActStep.running():
		_light()
	_sounds()
	waves.speaks = game.screens.top != null
	waves.strikes()
	if duel != null:
		duel.waits(game.is_quiet())
	if waves.speaks:
		stage.remi.hurt.safe = maxi(stage.remi.hurt.safe, AFTER_TALK)
	if game.is_quiet():
		if not game.layer.is_closing():
			wet.step()                                  # nobody stands in the water while somebody speaks
		return
	_quiet = _quiet + 1 if game.whisper.is_silent() and game.screens.remark.talk == null else 0
	if _line != "" and _quiet > QUIET:
		game.layer.line(tale.book.t(_line))
		_line = ""
	wet.step()
	waves.step()
	rank.step()
	if _returns > 0:
		_returns -= 1
		if _returns == 0:
			game.returns()
			return
	var remi := stage.remi
	if remi.st == "dead":
		return
	scraps.step()
	guide.step()
	if not is_fighting():
		way.step()
	_breath = maxi(_breath - 1, 0)
	if _proud > 0:                                   # a crowd is beaten: as soon as he stands still for a moment he lets the pencil turn, and whoever walks on is not held up
		_proud -= 1
		_calm = _calm + 1 if remi.st == "stand" and remi.on_floor and absf(remi.vel.x) < 0.1 else 0
		if _calm >= CALM_FOR:
			_proud = 0
			_calm = 0
			stage.skin.play("staff")
			MapSounds.play("twirl", remi.position)
	if _breath > 0 and (beats.now().has("talk") or beats.now().has("foes")) or not beats.begun and not MapWaves.is_near(beats.now(), remi.position.x):
		return
	for e in beats.step(remi.position.x, remi.on_floor):
		match e[0]:
			"begin": _begin(e[1])
			"hint": _hint(e[1])
			"done": _done(e[1])


# --- a beat ----------------------------------------------------------------------------------------------------------------------------------------

func _begin(row: Dictionary) -> void:
	hour = maxf(hour, float(row.get("hour", 0.0)))
	guide.begins()
	if row.has("music"):
		game.tune(row.music)
	if row.has("sign") and TalAsk.yes(str(row.get("sign_if", "")), tale):
		_folds(true)
		var x := float(row.sign[0])
		sign = MapSign.put(game.view.world, stage.floor_at(x), tale.book.t("sign." + row.sign[1]), row.sign.slice(2), game.screens)
		sign.tone = _paper(stage.tone_at(Vector2(x, stage.floor_at(x).y - 150.0)))
		MapSounds.play("sign", sign.position)
	if row.has("bar"):
		way.bar(row.bar)
	if row.has("lock"):
		waves.lock = Vector2(row.lock[0], row.lock[1])
		tale.now["met"] = beats.flag(row.id)
	if row.has("line"):
		_line = row.line
		_quiet = 0
	if row.has("thought"):
		game.whisper.thinks(row.thought)
	if row.do in ["wave", "duel"]:
		rank.begins(row)
	if row.do == "duel" or row.get("heals", false):
		_heals()
	if row.has("foes"):
		waves.calls(row)
	if row.do == "duel":
		duel.begins(row)
	if row.has("talk"):
		game.screens.talk(TalTalk.new(tale, row.talk))
		if row.do == "now":                             # it is ticked off already, though not a word was read yet
			game.screens.before.flags.erase(beats.flag(row.id))
	if row.do == "moment":
		game.moments.play(row.moment)


## The colour of a sign in the light there: by evening a little lighter than all around it, by night an old warm paper that does not shine.
func _paper(tone: Color) -> Color:
	var night := smoothstep(20.3, 20.8, hour)
	return tone.lerp(Color.WHITE, SIGNS * (1.0 - night)) * Color.WHITE.lerp(NIGHT_PAPER, night)


## The sign goes with its beat, unless it is still good for the next one.
func _folds(always: bool) -> void:
	if sign == null or not is_instance_valid(sign):
		sign = null
	elif always or not sign.has_meta("stays"):
		sign.goes()
		sign = null
	else:
		sign.remove_meta("stays")


func _done(row: Dictionary) -> void:
	if row.get("sign_stays", false) and sign != null:
		sign.set_meta("stays", true)
	_folds(false)
	if row.has("bar"):
		way.opens()
	if duel != null and row.id == "paid":
		duel.rises()
	if row.get("clears", false):
		tale.clear_room(stage.room)
		MapSounds.play("clear")
	if row.do != "now":
		game.whisper.passes()
	tale.do(row.get("does", []))
	game.keep()


func _hint(row: Dictionary) -> void:
	guide.hint(row)
	if sign != null and is_instance_valid(sign):
		MapSounds.play("sign", sign.position)


func _swung(at: Vector2, what: String) -> void:
	if what.begins_with("lampion"):
		MapSounds.play("lampion", at)
		beats.tell("swing")


func _won() -> void:
	_breath = MapDuel.STANDS * 2                       # he kneels first, then somebody speaks
	_ranks()
	beats.tell("duel")
	MapSounds.play("wave_over")


func _ranks() -> void:
	if rank.ends() < 0:
		return
	MapLetter.stamps(game, rank.last)
	if tale.now.has("again"):
		if MapRank.is_harder(tale):
			MapDeeds.counts(tale, "harder")
		_returns = MapLetter.STAYS + 60


## Before a bodyguard and before a boss she makes him whole: he meets them as fresh as the player is.
func _heals() -> void:
	var remi := stage.remi
	if remi.hp < tale.most_health() and stage.signs != null and stage.signs.numbers != null:
		stage.signs.numbers.say(tale.book.t("map_ui.healed"), remi.middle() - Vector2(0, 120), 1, Vector2.ZERO, "gift")
	remi.hp = maxi(remi.hp, tale.most_health())


func _beaten() -> void:
	_breath = BREATH
	_ranks()
	beats.tell("wave")
	MapSounds.play("wave_over")
	_proud = PROUD_FOR


# --- light and sound -------------------------------------------------------------------------------------------------------------------------------

func _light() -> void:
	if stage.place.hour < hour:
		stage.place.hour = minf(stage.place.hour + clampf((hour - stage.place.hour) * CATCHES, SLOW, SLOW * 6.0), hour)
	if sign != null and is_instance_valid(sign):
		sign.tone = _paper(stage.tone_at(sign.position + Vector2(0, -150)))


## The marsh is never quite still, and the pencil hums while it turns.
func _sounds() -> void:
	var now := smoothstep(18.8, 19.8, stage.place.hour)
	_night = now if _night < 0.0 else move_toward(_night, now, 0.01)
	MapSounds.goes_on("day", 1.0 - _night)
	MapSounds.goes_on("night", _night)
	var turns: bool = stage.remi.st in ["whirligig", "pencil_wheel"]
	_hums = move_toward(_hums, 1.0 if turns else 0.0, 0.14)
	MapSounds.goes_on("hum", _hums, 1.25 if stage.remi.st == "pencil_wheel" else 0.92 + 0.12 * _hums)
