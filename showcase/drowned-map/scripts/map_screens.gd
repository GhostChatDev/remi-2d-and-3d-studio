class_name MapScreens
extends TalScreens
## The screens of kit tale with the title, the settings and the buttons of this game.
##   var screens := MapScreens.of(tale, is_fighting); add_child(screens)       everything else as TalScreens says

const WAYS: Dictionary = {"act_left": "<", "act_right": ">", "act_up": "^", "act_down": "v"}       # the joystick

var before: Dictionary = {}              # the tale as it was before the talk that is open: this is what is saved while he reads


static func of(tale_: TalGame, is_fighting_: Callable) -> MapScreens:
	var s := MapScreens.new()
	s.tale = tale_
	s.fighting = is_fighting_
	s.talk_above = true
	return s


## The sticks pressed in are his second and third skill (MapKeys): they do not also eat or open the map. Food and map have their own buttons
## on a phone, and both are in the bag (Share on a controller). Whoever puts the skills elsewhere gets the sticks back for them.
func _ready() -> void:
	super()
	frees_sticks()


static func frees_sticks() -> void:
	if not InputMap.has_action("map_mana"):                 # the blue potion: R on keys (E guards)
		InputMap.add_action("map_mana")
		var key := InputEventKey.new()
		key.physical_keycode = KEY_R
		InputMap.action_add_event("map_mana", key)
	for action: String in ["tal_map", "tal_eat"]:
		if not InputMap.has_action(action):
			continue
		for e in InputMap.action_get_events(action):
			if e is InputEventJoypadButton:
				InputMap.action_erase_event(action, e)
		var own: int = ACTIONS[action][1]
		if not MapKeys.MOVES.any(func(m: String) -> bool: return MapKeys.pad(m) == own):
			var b := InputEventJoypadButton.new()
			b.device = -1
			b.button_index = own as JoyButton
			InputMap.action_add_event(action, b)
	if InputMap.has_action("tal_eat") and not MapKeys.MOVES.any(func(m: String) -> bool: return MapKeys.pad(m) == JOY_BUTTON_X):
		var x := InputEventJoypadButton.new()                  # Square drinks: what was a stroke is free
		x.device = -1
		x.button_index = JOY_BUTTON_X
		InputMap.action_add_event("tal_eat", x)


func open(what: String, id: String = "") -> void:
	var s: TalScreen = null
	match what:
		"map": s = MapFrame.new()
		"title": s = MapTitle.new()
		"settings": s = MapPageSettings.new()
		"keys": s = MapPageKeys.new()
		"touch": s = MapPageTouch.new()
		"again": s = MapPageAgain.new()
		"deeds": s = MapPageDeeds.new()
		"layout": s = MapPageLayout.new()
		"moves": s = MapPageMoves.new()
		"tree": s = MapPageTree.new()
		"nerin": s = MapPageNerin.new()
	if s == null:
		return super(what, id)
	s.what = what
	if what == "map":
		tab = what
	_show(s, what in ["keys", "again", "deeds", "touch", "layout", "moves", "tree", "nerin"] or what == "settings" and top != null and top.what == "title")


## Before somebody begins to speak: whoever quits in the middle of it hears it again, and nothing is given twice or lost.
func remembers() -> void:
	if before.is_empty():
		before = tale.now.duplicate(true)


func forgets() -> void:
	before = {}


func talk(t: TalTalk) -> void:
	if t != null:
		remembers()
	super(t)


func _serve_next() -> void:
	remembers()
	super()


## Everything has been read and nothing waits any more.
func _physics_process(delta: float) -> void:
	super(delta)
	if top == null and _waiting().is_empty():
		forgets()


## The button that the player really has: his own key, his controller, or the word on the thumb.
func button_name(action: String) -> String:
	if not action in MapKeys.MOVES:
		return super(action)
	if TchPad.on():
		return WAYS.get(action, TchPad.word_of(MapKeys.pad(action)))
	return MapKeys.name_of(action, by_pad)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion and absf(event.axis_value) > 0.5:
		MapPads.used(event.device)
	super(event)


## The big pad of a PlayStation controller, pressed: all his moves.
## Q drinks for his health, E for the blue bar. On a controller a flick of the right stick: left the red one, right the blue one, as they lie on the screen.
func _play_buttons() -> void:
	var skill: RemiSkill = skill_of.call() if skill_of.is_valid() else null
	var flick := 0.0
	for pad in Input.get_connected_joypads():
		var x := Input.get_joy_axis(pad, JOY_AXIS_RIGHT_X)
		if absf(x) > absf(flick):
			flick = x
	var side := -1 if flick < -FLICK else 1 if flick > FLICK else 0
	var flicked := side != 0 and _side == 0
	_side = side
	if flicked and side < 0:
		MapQuick.drink(self, MapQuick.HP, skill)
	elif InputMap.has_action("map_mana") and Input.is_action_just_pressed("map_mana") or flicked and side > 0:
		MapQuick.drink(self, MapQuick.MP, skill)
	var down := MapPads.last >= 0 and Input.is_joy_button_pressed(MapPads.last, JOY_BUTTON_TOUCHPAD)
	var two: bool = get_parent() is MapGame and (get_parent() as MapGame).form != null          # then it changes the two of them (MapKeys.SWAP)
	if down and not _pad_down and not (two and top == null):
		open("moves")
	else:
		super()
	_pad_down = down


var _pad_down: bool = false
const FLICK: float = 0.7
var _side: int = 0                                      # where the right stick points


## Escape on the title only goes one step back: nobody loses the window by it.
func start(what: String, slot: int) -> void:
	if what == "leave" and top != null and top.what == "title":
		top.back()
		return
	super(what, slot)


var skill_of: Callable = Callable()                     # -> RemiSkill, or null: whose blue bar a potion fills


## The button for food drinks what lies on the red slot.
func quick_eat() -> void:
	MapQuick.drink(self, MapQuick.HP, skill_of.call() if skill_of.is_valid() else null)


## What stands before "Talk" or "Open": Triangle on a controller, the way up on keys.
func use_name() -> String:
	return MapPads.name_of(JOY_BUTTON_Y) if by_pad else button_name("act_up")
