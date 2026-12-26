class_name MapQuick
extends RefCounted
## The two quick slots under the faces: a potion for his health, one for his blue bar. What lies there is chosen in the bag; else the best there is.
##   MapQuick.which(tale, "hp") -> "health_potion" or ""      MapQuick.drink(screens, "mp")

const HP: String = "hp"
const MP: String = "mp"


static func which(tale: TalGame, slot: String) -> String:
	var chosen := str(tale.now.get("quick_" + slot, ""))
	if chosen != "" and tale.bag.count(chosen) > 0:
		return chosen
	for id: String in (["health_potion"] if slot == HP else ["mana_potion", "ink_tea", "moon_sugar"]):
		if tale.bag.count(id) > 0:
			return id
	if slot != HP:
		return ""
	var best := tale.bag.best_food()
	if best != "":
		return best
	for id: String in tale.bag.list("food"):                    # he is whole: what would be taken when he is not
		var it: Dictionary = tale.book.items[id]
		if not it.get("blue", false) and int(it.get("heals", 0)) > 0 and not it.get("always", false):
			return id
	return ""


## Drinks what lies in the slot. A word why not, if it cannot.
static func drink(screens: TalScreens, slot: String, skill: RemiSkill) -> bool:
	var tale := screens.tale
	var id := which(tale, slot)
	var why := ""
	if slot == HP and tale.now.health >= tale.most_health():
		why = "no.whole"
	elif slot == MP and is_instance_valid(skill) and skill.mana >= skill.most:
		why = "no.mana_full"
	elif id == "":
		why = "no.potion_" + slot
	var got := 0 if why != "" else tale.bag.eat(id)
	if got <= 0:
		screens.toasts.say(tale.book.t(why if why != "" else "no.potion_" + slot))
		SndBox.play("menu")
		return false
	SndBox.play("heal")
	screens.ate.emit(got)
	return true
