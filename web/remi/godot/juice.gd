class_name GameJuice
extends ActJuice
## Shake and kick of the picture, as much as GameData.SHAKE says: 1 as tested, 0 never, 2 twice.

var _was: float = 0.0
var _kicked: Vector2 = Vector2.ZERO


func _physics_process(delta: float) -> void:
	if trauma > _was:                      # what came in since the last step
		trauma = minf(_was + (trauma - _was) * GameData.SHAKE, 1.0)
	if kick.length() > _kicked.length():
		kick = _kicked + (kick - _kicked) * minf(GameData.SHAKE, 1.5)
	super(delta)
	_was = trauma
	_kicked = kick
