class_name MurPeople
extends RefCounted
## People, 16 x 21 pixels, four directions, a stand and two steps. One set of bodies drawn in letters, hair and hats
## laid over it, and colours per person. Letters: o outline, s skin, d skin in shade, h hair, H hair in shade,
## c coat, C coat in shade, t trousers, T trousers in shade, b boots, w white, e eye, a accent.

const W: int = 16
const H: int = 21
const FRONT: Array[String] = [
	"................", ".....oooooo.....", "....ohhhhhho....", "...ohhhhhhhho...", "...ohhhhhhhHo...", "...ohhhhhhhHo...", "...ohssssssHo...",
	"...osesssseso...", "...osesssseso...", "...odssssssdo...", "....oddssddo....", "...occcaaccCo...", "..occcccccccCo..", "..ocCccccccCCo..",
	"..osCcccccCCso..", "..osoaaaaaaoso..", "...oottttTToo...", "....ottotTTo....", "....ottoTTTo....", "....obbobbbo....", "....ooo.oooo...."]
const BACK: Array[String] = [
	"................", ".....oooooo.....", "....ohhhhhho....", "...ohhhhhhhho...", "...ohhhhhhhHo...", "...ohhhhhhhHo...", "...ohhhhhhhHo...",
	"...ohhhhhhHHo...", "...ohhhhhhHHo...", "...oHhhhhHHHo...", "....oHHHHHHo....", "...occcccccCo...", "..occcccccccCo..", "..ocCccccccCCo..",
	"..osCcccccCCso..", "..osoaaaaaaoso..", "...oottttTToo...", "....ottotTTo....", "....ottoTTTo....", "....obbobbbo....", "....ooo.oooo...."]
const SIDE: Array[String] = [
	"................", ".....oooooo.....", "....ohhhhhho....", "...ohhhhhhhho...", "...ohhhhhhhHo...", "...ossshhhhHo...", "...ossshhhhHo...",
	"...oesssshHHo...", "...oesssshHHo...", "...ossssddHo....", "....osssddo.....", "....occccCo.....", "....occcccCo....", "....occsCcCo....",
	"....occsCCCo....", "....oaaoaaao....", "....ottttTTo....", ".....ottTTo.....", ".....ottTTo.....", "....obbbbbo.....", "....ooooooo....."]
## legs of the two steps, from row 15 on
const STEP_FRONT: Array[String] = ["..ooaaaaaaoso...", "...ottttTTToo...", "....ottttTTo....", "....obbooTTo....", "....oooo.obo....", ".........ooo...."]
const STEP_SIDE_1: Array[String] = ["....oaaoaaao....", "....ottttTTo....", "...otttooTTTo...", "..obbto..oTTbo..", "..obbo....obbo..", "...oo......oo..."]
const STEP_SIDE_2: Array[String] = ["....oaaoaaao....", "....ottttTTo....", ".....ottTTo.....", ".....oTtTo......", ".....obbbo......", ".....ooooo......"]
## laid over the head: front, back, side
const HEADS: Dictionary = {
	"short": [[], [], []],
	"long": [["", "", "", "", "", "", "..oh........Ho..", "..oh........Ho..", "..oh........Ho..", "..ohH......HHo..", "..ohHo....oHHo..", "...oo......oo..."],
		["", "", "", "", "", "", "..ohhhhhhhhhHo..", "..ohhhhhhhhHHo..", "..ohhhhhhhhHHo..", "..ohhhhhhhHHHo..", "..ohhhhhhHHHHo..", "...ohhhHHHHHo...", "....oooooooo...."],
		["", "", "", "", "", "", "........hhhhHo..", "........hhhhHo..", "........hhhHHo..", ".......hhhhHHo..", ".......hhhHHHo..", "........oooooo.."]],
	"hat": [["....oaaaaaao....", "...oaaaaaaaao...", "...oaaaaaaaao...", "..oaaaaaaaaaao..", ".oawwwwwwwwwwao.", ".oooooooooooooo."],
		["....oaaaaaao....", "...oaaaaaaaao...", "...oaaaaaaaao...", "..oaaaaaaaaaao..", ".oawwwwwwwwwwao.", ".oooooooooooooo."],
		["....oaaaaaao....", "...oaaaaaaaao...", "...oaaaaaaaao...", "..oaaaaaaaaaao..", ".oawwwwwwwwwwao.", ".oooooooooooooo."]],
	"cap": [["", "....oaaaaaao....", "...oaaaaaaaao...", "...oaaawwaaao...", "...oaaaaaaaao...", "..oooooooooooo.."],
		["", "....oaaaaaao....", "...oaaaaaaaao...", "...oaaaaaaaao...", "...oaaaaaaaao...", "...oaaaaaaaao..."],
		["", "....oaaaaaao....", "...oaaaaaaaao...", "...oaaaaaaaao...", ".ooaaaaaaaaao...", ".ooooooooooo...."]],
	"bun": [["......ohho......", ".....ohhHHo....."], ["......ohho......", ".....ohhHHo....."], ["........ohho....", ".......ohhHHo..."]],
	"hood": [["....oooooooo....", "...occccccccCo..", "..occccccccCCo..", "..occooooooCCo..", "..oco......oCo..", "..oco......oCo..", "..oco......oCo..", "..oco......oCo..", "..oco......oCo..", "..occo....oCCo..", "...occooooCCo..."],
		["....oooooooo....", "...ocCccccccCo..", "..occccccccCCo..", "..occccccccCCo..", "..occccccccCCo..", "..occccccccCCo..", "..occccccccCCo..", "..occccccccCCo..", "..occccccCCCCo..", "...occccCCCCo...", "...occCCCCCCo..."],
		["....oooooooo....", "...occccccccCo..", "..occccccccCCo..", "..oocccccccCCo..", "...oocccccccCo..", ".....occccccCo..", ".....occccccCo..", "......occccCCo..", "......occcCCCo..", ".....occcCCCo...", "....occcCCCo...."]]}
## skin, hair, coat, trousers, accent, head
const LOOKS: Dictionary = {
	"hero": ["#f0c49a", "#7a3e2c", "#2f8f8a", "#44506e", "#f0b43c", "hat"], "wren": ["#e8b48c", "#2c2a3c", "#8a3c5c", "#3a3a54", "#d8d0c0", "hood"],
	"oda": ["#c48a64", "#e4e0dc", "#5c6cb0", "#3c3c5c", "#e8c45c", "bun"], "gran": ["#eec4a4", "#c8c4cc", "#c06c5c", "#6c5470", "#f4e4c4", "bun"],
	"cass": ["#8c5a40", "#26222e", "#d0902c", "#4a3c3c", "#b43c34", "long"], "guard": ["#d8a47c", "#5a4030", "#54749c", "#38445c", "#d8b04c", "cap"],
	"cutter": ["#f0c49a", "#c88c3c", "#6c9c4c", "#6c5240", "#d8c07c", "hat"], "kid": ["#f4cca8", "#b0502c", "#e0b040", "#4c7090", "#d0503c", "cap"],
	"girl": ["#d8a078", "#3c2c30", "#d87c90", "#7c4c6c", "#f8e8c8", "long"], "miner": ["#dca880", "#4c3c34", "#94643c", "#54505c", "#f0c040", "cap"],
	"keeper": ["#f0c8a4", "#8c4c30", "#f0e8d8", "#7c5c78", "#6cb0a0", "bun"], "seller": ["#a87050", "#2c242c", "#4c8c60", "#54483c", "#f0d070", "short"],
	"monk": ["#e4b890", "#6c6470", "#8480a8", "#4c4868", "#c8c4d8", "hood"], "old": ["#e8bc98", "#d8d4d0", "#74685c", "#4c4440", "#a09078", "short"]}

static var _kept: Dictionary = {}


## step 0 stands, 1 and 2 are the two steps.
static func texture(look: String, face: String, step: int = 0) -> Texture2D:
	var key := [look, face, step]
	if not _kept.has(key):
		_kept[key] = ImageTexture.create_from_image(image(look, face, step))
	return _kept[key]


static func image(look: String, face: String, step: int = 0) -> Image:
	var side: bool = face in ["left", "right"]
	var rows: Array = (FRONT if face == "down" else (BACK if face == "up" else SIDE)).duplicate()
	if step > 0:
		var legs := STEP_FRONT if not side else (STEP_SIDE_1 if step == 1 else STEP_SIDE_2)
		for n in legs.size():
			rows[15 + n] = legs[n]
	var l: Array = LOOKS[look]
	var colours := {"o": Color("#241c30"), "w": Color("#faf4e8"), "e": Color("#241c30"), "b": Color("#4a3430"), "a": Color(l[4])}
	for pair: Array in [["s", "d", 0], ["h", "H", 1], ["c", "C", 2], ["t", "T", 3]]:
		colours[pair[0]] = Color(l[pair[2]])
		colours[pair[1]] = Color(l[pair[2]]).lerp(Color("#3a2458"), 0.32)
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	_lay(img, rows, colours, 0)
	if step > 0 and not side and step == 2:
		var legs := img.get_region(Rect2i(0, 15, W, 6))
		legs.flip_x()
		img.blit_rect(legs, Rect2i(0, 0, W, 6), Vector2i(0, 15))
	_lay(img, HEADS[l[5]][0 if face == "down" else (1 if face == "up" else 2)], colours, 0)
	if step > 0 and not (side and step == 2):   # one pixel lower while a foot is out
		var upper := img.get_region(Rect2i(0, 0, W, 15))
		img.fill_rect(Rect2i(0, 0, W, 1), Color(0, 0, 0, 0))
		img.blit_rect(upper, Rect2i(0, 0, W, 15), Vector2i(0, 1))
	if face == "right":
		img.flip_x()
	return img


static func _lay(img: Image, rows: Array, colours: Dictionary, from: int) -> void:
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] != ".":
				img.set_pixel(x, y + from, colours[rows[y][x]])
