class_name MapHard
extends RefCounted
## Five difficulties. Three are open from the start; winning both stories on the third opens the fourth, on the fourth the fifth.
## A game keeps its own (tale.now.hard), which can be changed in the settings; what is open is kept for all games (MapSettings "opened").
##   MapHard.of(tale) -> 1 .. 5      MapHard.welcomes(f, tale)      MapHard.more(["nibbler", ...], tale) -> more of them

const MOST: int = 5
const USUAL: int = 3                                         # the game as it was drawn
const FIRST_OPEN: int = 3
const HEALTH: Array[float] = [0.7, 0.85, 1.0, 1.3, 1.6]      # of a foe
const HURT: Array[float] = [0.6, 0.8, 1.0, 1.25, 1.55]       # of what a foe does
const REST: Array[float] = [1.25, 1.1, 1.0, 0.9, 0.8]        # how long a foe waits before it strikes again
const EXTRA: Array[float] = [0.0, 0.0, 0.0, 0.35, 0.65]      # so many more come in a wave
const TURNS: Array[int] = [0, 0, 0, 1, 1]                    # and so many more of them may strike at once
const PAY: Array[float] = [1.0, 1.0, 1.0, 1.25, 1.5]         # experience for each
const HELPS: float = 0.12                                    # so much softer for each fall in one room after the second
const LEAST_BITE: float = 0.45
const ONCE: Array[String] = ["folded_stag", "rusthull", "shutter_guard", "bailiff", "huntsman", "old_nibbler", "lancer"]      # nobody is copied of these

static var pending: int = USUAL                              # chosen on the title, for the game that is about to begin


static func of(tale: TalGame) -> int:
	return clampi(int(tale.now.get("hard", USUAL)), 1, MOST)


static func set_(tale: TalGame, n: int) -> void:
	tale.now["hard"] = clampi(n, 1, opened())


static func opened() -> int:
	return clampi(int(MapSettings.now.get("opened", FIRST_OPEN)), FIRST_OPEN, MOST)


## A game begins: it gets what was chosen on the title.
static func begins(tale: TalGame) -> void:
	if not tale.now.has("hard"):
		tale.now["hard"] = clampi(pending, 1, opened())
	pending = USUAL


## Both stories are won. True if that opened the next one.
static func finished(tale: TalGame) -> bool:
	var at := of(tale)
	if at < FIRST_OPEN or at >= MOST or at < opened():
		return false
	MapSettings.now["opened"] = at + 1
	MapSettings.save()
	return true


## What a fall in this room is worth to him next time.
static func helps(tale: TalGame) -> float:
	if of(tale) > USUAL:
		return 1.0
	return maxf(1.0 - HELPS * maxi(int(tale.now.get("fell_in_" + str(tale.now.room), 0)) - 2, 0), LEAST_BITE)


static func welcomes(f: CmbFoe, tale: TalGame) -> void:
	var i := of(tale) - 1
	if i == USUAL - 1 and helps(tale) >= 1.0:
		return
	f.data = f.data.duplicate()
	f.data.damage = maxi(1, roundi(float(f.data.damage) * HURT[i] * helps(tale)))
	f.data.hp = maxi(1, roundi(float(f.data.hp) * HEALTH[i]))
	f.hp = int(f.data.hp)
	if f.data.has("rest"):
		f.data.rest = maxi(1, roundi(float(f.data.rest) * REST[i]))


## The same wave with more in it: copies of the small ones, taken in turn; a wave of great ones alone gets little nibblers with it.
static func more(names: Array, tale: TalGame) -> Array:
	var extra := ceili(names.size() * EXTRA[of(tale) - 1])
	if extra <= 0:
		return names
	var small: Array = names.filter(func(n: String) -> bool: return not n in ONCE)
	if small.is_empty():
		small = ["nibbler", "nibbler_small"]
	var out: Array = names.duplicate()
	for k in extra:
		out.append(small[k % small.size()])
	if of(tale) == MOST and names.size() >= 5:               # the last one sends a duelist into a great crowd
		out.append("lancer")
	return out


## A duelist's blows take their weight from its list, not from the foe: this says how much of it reaches him.
static func bite(tale: TalGame) -> float:
	return HURT[of(tale) - 1] * helps(tale)


static func turns(usual: int, tale: TalGame) -> int:
	return usual + TURNS[of(tale) - 1]
