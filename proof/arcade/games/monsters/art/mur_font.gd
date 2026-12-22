class_name MurFont
extends RefCounted
## The letters of Murmur Vale: drawn here line by line, as wide as they need, 7 high and up to 2 below the line.
## Letters with marks (é, ü, ñ ...) are put together from a letter and a mark, so other languages work too.

const LINE: int = 13          # from one line of text to the next
const HEIGHT: int = 9
const SPACE: int = 3
const BLOCKS: Array = [
["A B C D E F G H I J K L M", """
.###. ####. .###. ####. ##### ##### .###. #...# ### ..### #...# #.... #...#
#...# #...# #...# #...# #.... #.... #...# #...# .#. ...#. #..#. #.... ##.##
#...# #...# #.... #...# #.... #.... #.... #...# .#. ...#. #.#.. #.... #.#.#
##### ####. #.... #...# ####. ####. #.### ##### .#. ...#. ##... #.... #.#.#
#...# #...# #.... #...# #.... #.... #...# #...# .#. ...#. #.#.. #.... #...#
#...# #...# #...# #...# #.... #.... #...# #...# .#. #..#. #..#. #.... #...#
#...# ####. .###. ####. ##### #.... .###. #...# ### .##.. #...# ##### #...#
"""],
["N O P Q R S T U V W X Y Z", """
#...# .###. ####. .###. ####. .#### ##### #...# #...# #...# #...# #...# #####
##..# #...# #...# #...# #...# #.... ..#.. #...# #...# #...# #...# #...# ....#
#.#.# #...# #...# #...# #...# #.... ..#.. #...# #...# #...# .#.#. .#.#. ...#.
#..## #...# ####. #...# ####. .###. ..#.. #...# #...# #.#.# ..#.. ..#.. ..#..
#...# #...# #.... #.#.# #.#.. ....# ..#.. #...# #...# #.#.# .#.#. ..#.. .#...
#...# #...# #.... #..#. #..#. ....# ..#.. #...# .#.#. ##.## #...# ..#.. #....
#...# .###. #.... .##.# #...# ####. ..#.. .###. ..#.. #...# #...# ..#.. #####
"""],
["a b c d e f g h i j k l m", """
..... #.... .... ....# ..... ..## ..... #.... # ..# #... #. .....
..... #.... .... ....# ..... .#.. ..... #.... . ... #... #. .....
.###. ####. .### .#### .###. #### .#### ####. # ..# #..# #. ####.
....# #...# #... #...# #...# .#.. #...# #...# # ..# #.#. #. #.#.#
.#### #...# #... #...# ##### .#.. #...# #...# # ..# ##.. #. #.#.#
#...# #...# #... #...# #.... .#.. #...# #...# # ..# #.#. #. #.#.#
.#### ####. .### .#### .###. .#.. .#### #...# # ..# #..# .# #.#.#
..... ..... .... ..... ..... .... ....# ..... . #.# .... .. .....
..... ..... .... ..... ..... .... .###. ..... . .#. .... .. .....
"""],
["n o p q r s t u v w x y z", """
..... ..... ..... ..... .... .... .#.. ..... ..... ..... ..... ..... ....
..... ..... ..... ..... .... .... .#.. ..... ..... ..... ..... ..... ....
####. .###. ####. .#### #.## .### #### #...# #...# #...# #...# #...# ####
#...# #...# #...# #...# ##.. #... .#.. #...# #...# #.#.# .#.#. #...# ...#
#...# #...# #...# #...# #... .##. .#.. #...# #...# #.#.# ..#.. #...# .##.
#...# #...# #...# #...# #... ...# .#.. #...# .#.#. #.#.# .#.#. #...# #...
#...# .###. ####. .#### #... ###. ..## .#### ..#.. .#.#. #...# .#### ####
..... ..... #.... ....# .... .... .... ..... ..... ..... ..... ....# ....
..... ..... #.... ....# .... .... .... ..... ..... ..... ..... .###. ....
"""],
["0 1 2 3 4 5 6 7 8 9 % + = * &", """
.###. .#. .###. .###. ...#. ##### .###. ##### .###. .###. ##..# ..... .... ..... .##..
#...# ##. #...# #...# ..##. #.... #.... ....# #...# #...# ##..# ..#.. .... #.#.# #..#.
#..## .#. ....# ....# .#.#. ####. #.... ...#. #...# #...# ...#. ..#.. #### .###. #..#.
#.#.# .#. ..##. ..##. #..#. ....# ####. ..#.. .###. .#### ..#.. ##### .... #.#.# .##..
##..# .#. .#... ....# ##### ....# #...# ..#.. #...# ....# .#... ..#.. #### ..... #.#.#
#...# .#. #.... #...# ...#. #...# #...# .#... #...# ....# #..## ..#.. .... ..... #..#.
.###. ### ##### .###. ...#. .###. .###. .#... .###. .###. #..## ..... .... ..... .##.#
"""],
[". , ! ? : ; ' \" - ( ) / _ < > ~", """
.. .. # .###. .. .. # #.# .... .# #. ....# ..... ...# #... .....
.. .. # #...# .. .. # #.# .... #. .# ....# ..... ..#. .#.. .....
.. .. # ....# ## .# . ... .... #. .# ...#. ..... .#.. ..#. .#...
.. .. # ..##. ## .# . ... #### #. .# ..#.. ..... #... ...# #.#.#
.. .. # ..#.. .. .. . ... .... #. .# .#... ..... .#.. ..#. ...#.
## .# . ..... ## .# . ... .... #. .# #.... ..... ..#. .#.. .....
## .# # ..#.. ## .# . ... .... .# #. #.... ##### ...# #... .....
.. #. . ..... .. #. . ... .... .. .. ..... ..... .... .... .....
"""]]
const MARKS: Dictionary = {"´": ["..#", ".#."], "`": ["#..", ".#."], "^": [".#.", "#.#"], "¨": ["#.#", "..."], "°": [".#.", ".#."], "≈": [".##", "##."]}
const JOINED: Dictionary = {
	"á": "a´", "é": "e´", "í": "i´", "ó": "o´", "ú": "u´", "à": "a`", "è": "e`", "ì": "i`", "ò": "o`", "ù": "u`",
	"â": "a^", "ê": "e^", "î": "i^", "ô": "o^", "û": "u^", "ä": "a¨", "ë": "e¨", "ï": "i¨", "ö": "o¨", "ü": "u¨", "å": "a°", "ñ": "n≈", "ã": "a≈", "õ": "o≈"}

static var _where: Dictionary = {}      # letter -> Rect2 in the sheet
static var _sheet: ImageTexture


static func _build() -> void:
	var img := Image.create_empty(1024, HEIGHT, false, Image.FORMAT_RGBA8)
	var x := 0
	for block: Array in BLOCKS:
		var letters: PackedStringArray = block[0].split(" ")
		var rows: PackedStringArray = block[1].strip_edges().split("\n")
		var cut: Array = []
		for row in rows:
			cut.append(row.split(" "))
		for n in letters.size():
			var wide: int = cut[0][n].length()
			for y in rows.size():
				for i in wide:
					if cut[y][n][i] == "#":
						img.set_pixel(x + i, y, Color.WHITE)
			_where[letters[n]] = Rect2(x, 0, wide, HEIGHT)
			x += wide + 1
	for letter: String in JOINED:
		var from: Rect2 = _where[JOINED[letter][0]]
		var wide := maxi(int(from.size.x), 3)
		var shift := (wide - int(from.size.x)) / 2
		img.blit_rect(img, Rect2i(from), Vector2i(x + shift, 0))
		for y in 2:
			for i in wide:
				img.set_pixel(x + i, y, Color(0, 0, 0, 0))
				var m := i - (wide - 3) / 2
				if m >= 0 and m < 3 and MARKS[JOINED[letter][1]][y][m] == "#":
					img.set_pixel(x + i, y, Color.WHITE)
		_where[letter] = Rect2(x, 0, wide, HEIGHT)
		x += wide + 1
	_sheet = ImageTexture.create_from_image(img)


static func has(letter: String) -> bool:
	if _where.is_empty():
		_build()
	return letter == " " or _where.has(letter)


static func width(text: String) -> int:
	if _where.is_empty():
		_build()
	var w := 0
	for letter in text:
		w += SPACE + 1 if letter == " " else int(_where.get(letter, _where["?"]).size.x) + 1
	return maxi(0, w - 1)


## Draws one line. shown: how many letters (for typing), -1 for all. shade: the soft shadow, or clear for none.
static func write(on: CanvasItem, at: Vector2, text: String, ink: Color, shown: int = -1, shade: Color = Color(0, 0, 0, 0)) -> void:
	if _where.is_empty():
		_build()
	var x := at.x
	for n in text.length() if shown < 0 else mini(shown, text.length()):
		if text[n] == " ":
			x += SPACE + 1
			continue
		var from: Rect2 = _where.get(text[n], _where["?"])
		if shade.a > 0.0:
			on.draw_texture_rect_region(_sheet, Rect2(x + 1, at.y, from.size.x, HEIGHT), from, shade)
			on.draw_texture_rect_region(_sheet, Rect2(x, at.y + 1, from.size.x, HEIGHT), from, shade)
		on.draw_texture_rect_region(_sheet, Rect2(x, at.y, from.size.x, HEIGHT), from, ink)
		x += from.size.x + 1


## Cuts a text into lines that fit.
static func wrap(text: String, wide: int) -> PackedStringArray:
	var out := PackedStringArray()
	for piece in text.split("\n"):
		var line := ""
		for word in piece.split(" "):
			var longer := word if line == "" else line + " " + word
			if width(longer) > wide and line != "":
				out.append(line)
				line = word
			else:
				line = longer
		out.append(line)
	return out
