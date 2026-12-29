class_name CmbBalance
extends RefCounted
## The balance of ONE fighter, foe or hero: blocks, hits and repels take from it, time gives it back. The one who has lost all of it is open.
##   var b := CmbBalance.make({"most": 100, "back": 12, "waits": 50, "low": 0.2})
##   b.add(18.0)            lost so much of it; true: that was the last bit, and the signal broken came
##   b.step(hp / most_hp)   once a step. The lower the health, the slower it comes back
## `now` is what is LOST: 0 stands firm, `most` is broken. For a picture: part(), 0 to 1, and nothing to show while it is 0.

signal broken

const USUAL: Dictionary = {"most": 100.0, "back": 12.0, "waits": 50, "low": 0.2}

var now: float = 0.0
var most: float = 100.0
var back: float = 12.0                 # a second, with all health
var waits: int = 50                    # steps without a touch before it begins to come back
var low: float = 0.2                   # part of `back` that is left with no health
var is_broken: bool = false            # until mend()
var quiet: int = 0                     # steps since it was touched


static func make(numbers: Dictionary = {}) -> CmbBalance:
	var b := CmbBalance.new()
	var n := USUAL.merged(numbers, true)
	b.most = maxf(float(n.most), 1.0)
	b.back = float(n.back)
	b.waits = int(n.waits)
	b.low = float(n.low)
	return b


## So much is lost. With `breaks` false the last bit stays: a repel in time never breaks who repels.
func add(much: float, breaks: bool = true) -> bool:
	if is_broken or much <= 0.0:
		return false
	quiet = 0
	now = minf(now + much, most if breaks else maxf(now, most - 1.0))
	if now < most:
		return false
	is_broken = true
	broken.emit()
	return true


## health: 0 to 1. times: faster or slower than usual for this step.
func step(health: float = 1.0, times: float = 1.0) -> void:
	quiet += 1
	if not is_broken and quiet > waits and now > 0.0:
		now = maxf(now - back * lerpf(low, 1.0, clampf(health, 0.0, 1.0)) * times / 60.0, 0.0)


func part() -> float:
	return now / most


## On his feet again, with this part of it still lost.
func mend(still_lost: float = 0.0) -> void:
	is_broken = false
	now = most * clampf(still_lost, 0.0, 0.95)
	quiet = 0
