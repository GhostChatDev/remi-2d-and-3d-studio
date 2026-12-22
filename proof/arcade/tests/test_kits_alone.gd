extends KitAlone
## Every kit that has no test of its own beside this one, a new one too.


func run() -> void:
	for kit in kits():
		if not kit in ["action", "fight", "net", "rig"]:
			one(kit)
