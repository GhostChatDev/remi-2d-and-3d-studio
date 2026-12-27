class_name GameArm
extends Node2D
## What somebody holds. His own pictures are painted with empty hands; the weapon is laid into the fist, where the sheet says that hand and tip are. So one
## weapon more costs no new picture of him. The weapons: game/arms.json, drawn once; art/arms.png is made of it by tools/pictures/arms.py.
##   arm = GameArm.give(hero, "saber")          arm.id = "pistol" changes it at once
## While he swings back it lies behind him, else before him, and his fist, cut out of his own picture, on top of the grip.

const ART: String = "res://art/arms"
const FIST: Rect2 = Rect2(-3, -3, 6, 6)      # of his picture, round the hand

static var _sheet: Texture2D = null
static var _book: Dictionary = {}

var id: String = ""
var back: String = ""                 ## a second one, that he carries on his back
var _skin: SprSkin
var _who: ActBody


static func book() -> Dictionary:
	if _book.is_empty():
		_book = JSON.parse_string(FileAccess.get_file_as_string(ART + ".json"))
		_sheet = load(ART + ".png")
	return _book


static func give(who: ActBody, weapon: String) -> GameArm:
	var arm := GameArm.new()
	book()
	arm.id = weapon
	arm._skin = who.skin as SprSkin
	arm._who = who
	arm.show_behind_parent = true
	arm.top = Node2D.new()
	arm.top.draw.connect(arm._draw_top)
	arm._skin.add_child(arm)
	arm._skin.add_child(arm.top)
	return arm


## The part that lies before him.
var top: Node2D


## px from the fist to its tip.
func reach() -> float:
	return book().arms[id].reach if book().arms.has(id) else 0.0


## [fist, direction] in the picture that is shown, from the feet, looking right.
func _held() -> Array:
	var s := _skin.shown
	var p := _skin.sheet.points(s.clip, s.phase, s.t)
	return [p.hand, laid(p.hand, (p.tip as Vector2) - p.base)] if p.has("hand") and p.has("tip") and p.has("base") else []


## A long one gives way to the ground: who stands on it holds it flatter, so that its tip never goes in. from: the fist, px from the feet.
func laid(from: Vector2, way: Vector2) -> Vector2:
	var most := -from.y / maxf(reach(), 1.0)
	var to := way.normalized()
	if not _who.on_floor or to.y <= most:
		return to
	most = clampf(most, -1.0, 1.0)
	return Vector2((-1.0 if to.x < 0.0 else 1.0) * sqrt(1.0 - most * most), most)


func _process(_delta: float) -> void:
	queue_redraw()
	top.queue_redraw()


func _draw() -> void:
	_lay(self, false)


func _draw_top() -> void:
	_lay(top, true)


func _lay(on: Node2D, before: bool) -> void:
	var held := _held()
	if held.is_empty() or not book().arms.has(id):
		return
	on.draw_set_transform(_skin.body.position, 0.0, Vector2(-1.0 if _skin.shown.facing < 0 else 1.0, 1.0))
	if back != "" and not before:
		var p := _skin.sheet.points(_skin.shown.clip, _skin.shown.phase, _skin.shown.t)
		var up: Vector2 = p.neck - p.hip
		_one(on, back, p.neck - up * 0.1 + up.orthogonal().normalized() * 3.0, (-up).rotated(0.62))
	var swung: bool = held[1].x < 0.0
	if swung != before:
		_one(on, id, held[0], held[1])
	if before:
		_fist(on, held[0])


func _one(on: Node2D, which: String, fist: Vector2, way: Vector2) -> void:
	var arm: Dictionary = book().arms[which]
	var n: Array = arm.at[posmod(roundi(way.angle() / TAU * float(book().ways)), int(book().ways))]
	on.draw_texture_rect_region(_sheet, Rect2(fist.round() - Vector2(n[4], n[5]), Vector2(n[2], n[3])), Rect2(n[0], n[1], n[2], n[3]))


func _fist(on: Node2D, at: Vector2) -> void:
	var sheet := _skin.sheet
	var s := _skin.shown
	var frames: Array = sheet._of(sheet.clips, s.clip, s.phase)
	var n: Array = frames[sheet.which(s.clip, s.phase, s.t, frames.size())]
	var from := Rect2(Vector2(n[4], n[5]) + at.round() + FIST.position, FIST.size).intersection(Rect2(0, 0, n[2], n[3]))
	if from.has_area():
		on.draw_texture_rect_region(sheet.texture, Rect2(from.position - Vector2(n[4], n[5]), from.size), Rect2(from.position + Vector2(n[0], n[1]), from.size))
