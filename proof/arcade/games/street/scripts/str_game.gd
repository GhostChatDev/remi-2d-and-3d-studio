class_name StrGame
extends Node2D
## Lantern Row as a pile of pages. step() runs once per physics step; everything else hangs on it.

signal left

var pad: StrPad
var save: StrSave
var pages: Array[StrPage] = []
var steps: int = 0
var ladder: StrLadder               # the arcade run that goes on; held here, pages only call back to it
var _curtain := ColorRect.new()     # dark for a moment when one page takes the place of all others
var number: int = 1                 # makes each match a different one


func _init() -> void:
	save = StrSave.new()
	pad = StrPad.new(save.data.pads)
	pad.caught.connect(func(_who: int, _action: String) -> void: keep())
	number = randi() % 100000


func _ready() -> void:
	_curtain.size = Vector2(StrMain.SIZE)
	_curtain.color = StrUi.INK
	_curtain.z_index = 100
	add_child(_curtain)
	SndBox.set_volume("Music", save.data.music)
	SndBox.set_volume("Sfx", save.data.sfx)
	show_only(StrTitle.new())


func step() -> void:
	steps += 1
	pad.step()
	_curtain.color.a = maxf(0.0, _curtain.color.a - 0.08)
	if pages.is_empty():
		return
	var top := pages[-1]
	top.age += 1
	for p in pages.duplicate():
		if p != top and not p.is_queued_for_deletion():
			p.beneath()
	if top == self.top():                # a page below may have taken it away
		top.step()
	for p in pages:
		if p.visible:
			p.queue_redraw()
	TchPad.use("play" if self.top() is StrFight else "menu")


func push(page: StrPage) -> void:
	page.game = self
	if page.covers:
		for p in pages:
			p.visible = false
	pages.append(page)
	add_child(page)
	page.open()


func pop() -> void:
	var gone: StrPage = pages.pop_back()
	gone.queue_free()
	if pages.is_empty():
		return
	for i in range(pages.size() - 1, -1, -1):
		pages[i].visible = true
		if pages[i].covers:
			break
	pages[-1].back_on_top()


func show_only(page: StrPage) -> void:
	for p in pages:
		p.queue_free()
	pages.clear()
	_curtain.color.a = 1.0
	push(page)


func top() -> StrPage:
	return pages[-1] if not pages.is_empty() else null


func keep() -> void:
	save.data.pads = pad.to_save()
	save.write()


func next_number() -> int:
	number += 1
	return number


func calm() -> bool:
	return save.data.calm


## Keys as letters go to a page that asks for them.
func typed(event: InputEvent) -> void:
	if top() is StrTyping:
		(top() as StrTyping).typed(event)


## The window lost its focus: a running fight waits.
func lost_focus() -> void:
	if top() is StrFight and (top() as StrFight).mode != "online":
		(top() as StrFight).pause()


func leave() -> void:
	keep()
	SndBox.stop_music(0.2)
	left.emit()
