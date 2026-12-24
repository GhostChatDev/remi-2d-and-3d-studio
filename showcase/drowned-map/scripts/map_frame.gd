class_name MapFrame
extends TalFrame
## The big frame of kit tale with the map of this game in it.

func build() -> void:
	super()
	var all := page.get_parent()
	var old := page
	page = MapPageMap.new()
	page.frame = self
	all.remove_child(old)
	old.free()
	TalLook.fill(page)
	all.add_child(page)
	page.build()
