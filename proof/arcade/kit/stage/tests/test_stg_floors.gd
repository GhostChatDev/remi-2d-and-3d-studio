extends TestKit
## Storeys of a map: which there are, where their floors and ceilings are, and that a room from a sentence dresses each of them.

const TOWER: Array = [
	"########################################",
	"########################################",
	"#                                      #", "#                                      #", "#                                      #", "#                                      #", "#                                      #", "#                                      #", "#                                      #",
	"#  P         ,'##',                    #",
	"################################|  #####",
	"################################|  #####",
	"#                               |      #", "#                               |      #", "#                               |      #", "#                               |      #", "#                               |      #", "#                               |      #", "#                               |      #",
	"#                      ^^^      |      #",
	"####|###################################",
	"####|###################################",
	"#   |                                  #", "#   |                                  #", "#   |                                  #", "#   |                                  #", "#   |                                  #", "#   |                                  #", "#   |                                  #",
	"#   |                                  #",
	"########################################",
	"########################################"]


func run() -> void:
	var map := ActMap.make(TOWER)
	_storeys(map)
	_dressed(map)
	map.free()
	var hall := ActMap.make(["##############", "#            #", "#            #", "#            #", "#            #", "#     #      #", "#    ###  ,'##", "#P  /###\\,'###", "##############"])
	var one := StgFloors.of(hall)
	check(one.size() == 1 and one[0].floor == 8 * 16 and one[0].home and StgFloors.ground(one[0], 6 * 16 + 8) == 5 * 16, "hills and steps are one storey: %s" % [one.map(func(s: Dictionary) -> int: return s.floor)])
	hall.free()


func _storeys(map: ActMap) -> void:
	var all := StgFloors.of(map)
	check(all.map(func(s: Dictionary) -> int: return s.floor) == [30 * 16, 20 * 16, 10 * 16], "three floors, the lowest first: %s" % [all.map(func(s: Dictionary) -> int: return s.floor)])
	check(all.map(func(s: Dictionary) -> bool: return s.home) == [false, false, true], "the hero starts on the highest")
	check(StgFloors.head(all[1], 200) == 12 * 16 and StgFloors.head(all[0], 200, 40) == 22 * 16, "and each has its own ceiling")


## Each storey has light and things of its own, on its own ground, and none is cut through by a floor.
func _dressed(map: ActMap) -> void:
	var place := StgWords.place("an old hall, two tall windows, columns, two torches, two red banners, a lantern", {"map": map, "seed": 9})
	check(place.level, "in a house of more than one floor near and far go up and down together")
	for s in StgFloors.of(map):
		var here: Array = place.lamps.filter(func(l: Dictionary) -> bool: return l.at[1] < s.floor and l.at[1] > StgFloors.head(s, l.at[0]))
		check(here.filter(func(l: Dictionary) -> bool: return l.shows == "torch" and l.at[1] + l.stand == map.floor_at(l.at[0], l.at[1])).size() >= 2, "torches stand on the floor at %d px: %d lamps" % [s.floor, here.size()])
		check(here.any(func(l: Dictionary) -> bool: return l.shows == "lantern" and l.at[1] - 14 - l.long == StgFloors.head(s, l.at[0])), "and a lantern hangs from its ceiling")
	StgGround.folder = "user://test_floors"
	var room := StgWords.room(place, map)
	check(room.problems.is_empty() and room.level, "the room is made %s" % [room.problems])
	for l in room.layers:
		if l.has("texture") and not l.has("light"):
			check(l.texture.get_height() >= map.rows * 16, "layer %s is as high as the house: %d px" % [l.name, l.texture.get_height()])
	var wall: Image = room.layers.filter(func(l: Dictionary) -> bool: return l.name == "wall")[0].texture.get_image()
	for s in StgFloors.of(map):
		var open := 0
		var under := 0
		for x in wall.get_width():
			for y in range(StgFloors.head(s, 300), s.floor):
				open += int(wall.get_pixel(x, y).r8 == StgInk.EMPTY)
			for y in range(s.floor, mini(s.floor + 32, wall.get_height())):
				under += int(wall.get_pixel(x, y).r8 == StgInk.EMPTY)
		check(open > 1500 and under == 0, "the storey at %d has whole windows of its own: %d px of sky, %d under its floor" % [s.floor, open, under])
	room.free()
	for f in DirAccess.get_files_at(StgGround.folder):
		DirAccess.remove_absolute(StgGround.folder + "/" + f)
